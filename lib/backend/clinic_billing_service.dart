import 'package:cloud_firestore/cloud_firestore.dart';

import '/backend/notification_service.dart';

/// Factures patient : émises par un service de soins, encaissées par la Caisse.
class ClinicBillingService {
  static final _db = FirebaseFirestore.instance;
  static CollectionReference<Map<String, dynamic>> get _invoices => _db.collection('clinic_invoices');

  static const paymentMethods = ['Espèces', 'Mobile Money', 'Carte bancaire', 'Assurance'];

  static Future<void> issueInvoice({
    required String clinicId,
    required String clinicName,
    required String serviceId,
    required String serviceName,
    required String episodeId,
    required String patientUid,
    required String patientName,
    required List<Map<String, dynamic>> items,
    required String actorUid,
    required String actorName,
  }) async {
    final total = items.fold<int>(0, (acc, i) => acc +((i['amount'] as num?)?.toInt() ?? 0));
    await _invoices.add({
      'clinic_id': clinicId,
      'clinic_name': clinicName,
      'from_service_id': serviceId,
      'from_service_name': serviceName,
      'episode_id': episodeId,
      'patient_uid': patientUid,
      'patient_name': patientName,
      'items': items,
      'total': total,
      'status': 'pending',
      'created_by_uid': actorUid,
      'created_by_name': actorName,
      'created_at': FieldValue.serverTimestamp(),
    });
    if (patientUid.isNotEmpty) {
      await NotificationService.sendNotification(
        recipientUid: patientUid,
        title: '🧾 Facture à régler — $clinicName',
        message: 'Le service $serviceName a émis une facture de $total F CFA. Réglez-la à la caisse.',
        type: 'clinic_invoice',
      );
    }
  }

  /// Encaissement par la Caisse : la facture passe à « payée » et la recette entre au portefeuille.
  /// Nom de la personne qui encaisse : sa fiche dans l'établissement, sinon son compte.
  static Future<String> cashierName(String clinicId, String uid, String fallback) async {
    try {
      final member = await _db.collection('establishment_memberships').doc('${clinicId}_$uid').get();
      final name = (member.data()?['user_name'] ?? '').toString().trim();
      if (name.isNotEmpty) return name;
    } catch (_) {}
    return fallback.trim().isNotEmpty ? fallback.trim() : 'Caisse';
  }

  static Future<void> payInvoice({
    required String invoiceId,
    required Map<String, dynamic> invoice,
    required String method,
    required String actorUid,
    required String actorName,
  }) async {
    final ticketId = 'FAC-${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}';
    final batch = _db.batch();
    batch.update(_invoices.doc(invoiceId), {
      'status': 'paid',
      'payment_method': method,
      'ticket_id': ticketId,
      'paid_by_uid': actorUid,
      'paid_by_name': actorName,
      'paid_at': FieldValue.serverTimestamp(),
    });
    batch.set(_db.collection('clinic_transactions').doc(), {
      'clinic_uid': invoice['clinic_id'],
      'clinic_name': invoice['clinic_name'] ?? '',
      'ticket_id': ticketId,
      'invoice_id': invoiceId,
      'patient_name': invoice['patient_name'] ?? '',
      'prestation': 'Facture ${invoice['from_service_name'] ?? ''}',
      'amount': invoice['total'] ?? 0,
      'payment_method': method,
      'status': 'completed',
      'type': 'facture',
      'cashier_uid': actorUid,
      'cashier_name': actorName,
      'created_at': FieldValue.serverTimestamp(),
    });
    // Facture d'examen : le laboratoire peut lancer le prélèvement.
    final labOrderId = (invoice['lab_order_id'] ?? '').toString();
    if (labOrderId.isNotEmpty) {
      batch.update(_db.collection('lab_orders').doc(labOrderId), {
        'paid': true,
        'paid_at': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();

    // Reçu envoyé au patient. Le paiement reste enregistré même si l'envoi échoue.
    final patientUid = (invoice['patient_uid'] ?? '').toString();
    if (patientUid.isNotEmpty) {
      try {
        await NotificationService.sendNotification(
          recipientUid: patientUid,
          title: '🧾 Reçu de paiement $ticketId',
          message: '${invoice['clinic_name'] ?? 'Établissement'} : ${invoice['total'] ?? 0} F CFA payés ($method) '
              'pour ${invoice['from_service_name'] ?? 'vos soins'}. Encaissé par $actorName. Touchez pour le reçu.',
          type: 'clinic_receipt',
          referenceId: invoiceId,
        );
      } catch (_) {}
    }
  }

  static Future<void> cancelInvoice(String invoiceId) async {
    await _invoices.doc(invoiceId).update({
      'status': 'cancelled',
      'cancelled_at': FieldValue.serverTimestamp(),
    });
  }
}
