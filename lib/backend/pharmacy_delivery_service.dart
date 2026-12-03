import 'package:cloud_firestore/cloud_firestore.dart';

import 'dart:math';

import '/auth/firebase_auth/auth_util.dart';
import '/backend/notification_service.dart';

final _db = FirebaseFirestore.instance;

String _paymentLabel(Object? mode) => switch (mode) {
      'momo' => 'Mobile Money (MoMo)',
      'delivery_cash' => 'Au livreur',
      _ => 'Chez le caissier',
    };

/// Enregistre l'encaissement d'une commande avec le mode de paiement choisi par le patient.
/// L'identifiant fixe `order_<id>` empêche tout double comptage.
Future<void> recordOrderPayment(String orderId, Map<String, dynamic> order) async {
  if (orderId.isEmpty) return;
  final ref = _db.collection('transactions').doc('order_$orderId');
  if ((await ref.get()).exists) return;
  final total = order['total_price'] ?? 0;
  await ref.set({
    'order_id': orderId,
    'pharmacy_id': order['pharmacy_id'] ?? '',
    'pharmacy_name': order['pharmacy_name'] ?? '',
    'client_name': order['patient_name'] ?? 'Patient',
    'product_name': order['medicine_name'] ?? '',
    'quantity': order['quantity'] ?? 1,
    'amount': total,
    'total_price': total,
    'payment_method': order['payment_method'] ?? _paymentLabel(order['payment_mode']),
    'delivery_mode': order['delivery_mode'] ?? '',
    'type': 'commande',
    'created_at': FieldValue.serverTimestamp(),
  });
}

/// Vente sur ordonnance : une seule transaction `rx_<id>`, au montant fixé par la pharmacie.
Future<void> recordPrescriptionPayment(String prescriptionId, Map<String, dynamic> rx) async {
  if (prescriptionId.isEmpty) return;
  final ref = _db.collection('transactions').doc('rx_$prescriptionId');
  if ((await ref.get()).exists) return;
  final total = rx['total_price'] ?? 0;
  final meds = (rx['reserved_items'] as List? ?? const []).map((e) => e is Map ? e['name'] : e).join(', ');
  await ref.set({
    'prescription_id': prescriptionId,
    'pharmacy_id': rx['pharmacy_uid'] ?? rx['pharmacy_id'] ?? '',
    'pharmacy_name': rx['pharmacy_name'] ?? '',
    'client_name': rx['patient_name'] ?? 'Patient',
    'product_name': meds.isNotEmpty ? 'Ordonnance : $meds' : 'Ordonnance',
    'quantity': 1,
    'amount': total,
    'total_price': total,
    'payment_method': rx['payment_method'] ?? 'Chez le caissier',
    'delivery_mode': rx['delivery_mode'] ?? rx['delivery_type'] ?? '',
    'type': 'ordonnance',
    'created_at': FieldValue.serverTimestamp(),
  });
}

/// Étapes de livraison signées par le livreur.
enum DeliveryStep { pickup, inTransit, delivered }

extension DeliveryStepX on DeliveryStep {
  String get key => switch (this) {
        DeliveryStep.pickup => 'pickup',
        DeliveryStep.inTransit => 'in_transit',
        DeliveryStep.delivered => 'delivered',
      };

  String get label => switch (this) {
        DeliveryStep.pickup => 'Prise en charge à la pharmacie',
        DeliveryStep.inTransit => 'En route vers le patient',
        DeliveryStep.delivered => 'Remise au patient',
      };

  /// Statut de la livraison après cette étape.
  String get status => switch (this) {
        DeliveryStep.pickup => 'in_progress',
        DeliveryStep.inTransit => 'in_progress',
        DeliveryStep.delivered => 'delivered',
      };
}

/// Enregistre une étape signée : signature du livreur (PNG base64), heure, et à la remise le nom du réceptionnaire.
/// Met à jour la livraison, la commande et l'ordonnance liée, et encaisse la commande à la remise.
Future<void> signDeliveryStep({
  required String deliveryId,
  required Map<String, dynamic> delivery,
  required DeliveryStep step,
  required String signaturePng,
  String? receivedBy,
  String? code,
}) async {
  final now = Timestamp.now();
  final entry = {
    'step': step.key,
    'label': step.label,
    'livreur_uid': currentUserUid,
    'livreur_name': currentUserDisplayName,
    'signature': signaturePng,
    'signed_at': now,
    if (receivedBy != null && receivedBy.isNotEmpty) 'received_by': receivedBy,
  };

  final batch = _db.batch();
  batch.update(_db.collection('deliveries').doc(deliveryId), {
    'status': step.status,
    'delivery_status': step == DeliveryStep.inTransit ? 'in_transit' : step.status,
    'signatures.${step.key}': entry,
    'signature_log': FieldValue.arrayUnion([
      {'step': step.key, 'signed_at': now, 'livreur_uid': currentUserUid}
    ]),
    if (step == DeliveryStep.pickup) ...{
      'livreur_id': currentUserUid,
      'accepted_at': FieldValue.serverTimestamp(),
    },
    if (step == DeliveryStep.delivered) ...{
      'delivered_at': FieldValue.serverTimestamp(),
      'signature_confirmed': true,
      'signed_by': receivedBy ?? 'Patient',
      if (code != null) 'code_entered': code,
    },
    'updated_at': FieldValue.serverTimestamp(),
  });

  final orderId = (delivery['order_id'] ?? '').toString();
  if (orderId.isNotEmpty) {
    batch.update(_db.collection('orders').doc(orderId), {
      'delivery_status': step == DeliveryStep.inTransit ? 'in_transit' : step.status,
      if (step == DeliveryStep.delivered) 'status': 'delivered',
      'updated_at': FieldValue.serverTimestamp(),
    });
  }
  final prescriptionId = (delivery['prescription_id'] ?? '').toString();
  if (prescriptionId.isNotEmpty) {
    batch.update(_db.collection('prescriptions').doc(prescriptionId), {
      'delivery_status': step == DeliveryStep.inTransit ? 'in_transit' : step.status,
      if (step == DeliveryStep.delivered) 'status': 'delivered',
      'updated_at': FieldValue.serverTimestamp(),
    });
  }
  await batch.commit();

  if (step == DeliveryStep.delivered && orderId.isNotEmpty) {
    final order = await _db.collection('orders').doc(orderId).get();
    await recordOrderPayment(orderId, order.data() ?? delivery);
    await _recordCourierCash(orderId, order.data() ?? delivery);
  }
  if (step == DeliveryStep.delivered && prescriptionId.isNotEmpty) {
    final rx = await _db.collection('prescriptions').doc(prescriptionId).get();
    await recordPrescriptionPayment(prescriptionId, rx.data() ?? delivery);
  }
}

/// Espèces encaissées par le livreur : la pharmacie voit ce que chaque livreur lui doit.
Future<void> _recordCourierCash(String orderId, Map<String, dynamic> order) async {
  final mode = (order['payment_mode'] ?? '').toString();
  final label = (order['payment_method'] ?? '').toString().toLowerCase();
  if (mode != 'delivery_cash' && !label.contains('livreur')) return;
  final ref = _db.collection('courier_cash').doc(orderId);
  try {
    if ((await ref.get()).exists) return;
  } catch (_) {}
  await ref.set({
    'order_id': orderId,
    'livreur_uid': currentUserUid,
    'livreur_name': currentUserDisplayName,
    'pharmacy_id': order['pharmacy_id'] ?? '',
    'patient_name': order['patient_name'] ?? '',
    'amount': order['total_price'] ?? 0,
    'status': 'due',
    'created_at': FieldValue.serverTimestamp(),
  });
}

/// Code de remise à 4 chiffres : visible par le patient, demandé au livreur à la remise.
Future<void> createDeliveryCode({
  required String deliveryId,
  required String patientUid,
  required String pharmacyId,
}) async {
  if (deliveryId.isEmpty || patientUid.isEmpty) return;
  final ref = _db.collection('delivery_codes').doc(deliveryId);
  try {
    if ((await ref.get()).exists) return;
  } catch (_) {}
  final code = (1000 + Random.secure().nextInt(9000)).toString();
  await ref.set({
    'code': code,
    'patient_uid': patientUid,
    'pharmacy_id': pharmacyId,
    'created_at': FieldValue.serverTimestamp(),
  });
}

/// Client absent : la livraison, la commande et l'ordonnance passent « non récupérée »
/// et la pharmacie est prévenue pour remettre le produit en stock.
Future<void> markDeliveryNotCollected(String deliveryId, Map<String, dynamic> delivery) async {
  final batch = _db.batch();
  final upd = {
    'status': 'non_recupere',
    'delivery_status': 'non_recupere',
    'updated_at': FieldValue.serverTimestamp(),
  };
  batch.update(_db.collection('deliveries').doc(deliveryId), upd);
  final orderId = (delivery['order_id'] ?? '').toString();
  if (orderId.isNotEmpty) batch.update(_db.collection('orders').doc(orderId), upd);
  final prescriptionId = (delivery['prescription_id'] ?? '').toString();
  if (prescriptionId.isNotEmpty) batch.update(_db.collection('prescriptions').doc(prescriptionId), upd);
  await batch.commit();
  final pharmacyId = (delivery['pharmacy_id'] ?? '').toString();
  if (pharmacyId.isNotEmpty) {
    await NotificationService.sendNotification(
      recipientUid: pharmacyId,
      title: '📦 Livraison non récupérée',
      message: '${delivery['medicine_name'] ?? 'Commande'} pour ${delivery['patient_name'] ?? 'le patient'} '
          'revient à la pharmacie. Remettez-la en stock depuis vos commandes.',
      type: 'delivery',
      referenceId: orderId.isNotEmpty ? orderId : deliveryId,
    );
  }
}
