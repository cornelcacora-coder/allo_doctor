import 'package:cloud_firestore/cloud_firestore.dart';

import '/auth/firebase_auth/auth_util.dart';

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
  }
}
