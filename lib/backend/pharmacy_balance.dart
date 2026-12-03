import 'package:cloud_firestore/cloud_firestore.dart';

/// Vrai si le libellé désigne du Mobile Money (affichage et choix en caisse).
bool isMobileMoneySale(Map<String, dynamic> t) =>
    t['type'] != 'retrait' &&
    RegExp(r'momo|mobile money|airtel', caseSensitive: false).hasMatch('${t['payment_method'] ?? ''}');

double _amount(dynamic v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;

/// Commandes et ordonnances dont la vente est déjà écrite en caisse : à ne pas compter une 2e fois.
Set<String> cashedSources(Iterable<Map<String, dynamic>> transactions) => {
      for (final t in transactions)
        for (final k in const ['order_id', 'prescription_id'])
          if ((t[k] ?? '').toString().isNotEmpty) t[k].toString(),
    };

Set<String> deliveredOrderIds(Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> orders) => {
      for (final o in orders)
        if (o.data()['status'] == 'delivered') o.id,
    };

/// Solde retirable : seulement l'argent réellement reçu par la plateforme (paiement MoMo
/// confirmé par MTN, hors test), pour des commandes remises au patient.
/// Pour la pharmacie, les demandes de retrait en attente sont déjà réservées.
double pharmacyAvailable(
  Iterable<Map<String, dynamic>> momoPayments,
  Set<String> delivered,
  Iterable<Map<String, dynamic>> withdrawals, {
  bool countPending = true,
}) {
  var total = 0.0;
  for (final p in momoPayments) {
    if (p['status'] == 'successful' && p['test'] != true && delivered.contains(p['order_id'])) {
      total += _amount(p['amount']);
    }
  }
  for (final w in withdrawals) {
    final s = (w['status'] ?? '').toString();
    final done = s == 'paid' || s == 'approved' || s == 'completed';
    if (done || (countPending && s == 'pending')) total -= _amount(w['amount']);
  }
  return total > 0 ? total : 0;
}

/// Paiements reçus qui ne sont pas encore retirables : test, ou commande pas encore remise.
({double test, double waiting}) momoOnHold(
    Iterable<Map<String, dynamic>> momoPayments, Set<String> delivered) {
  var test = 0.0, waiting = 0.0;
  for (final p in momoPayments) {
    if (p['status'] != 'successful') continue;
    if (p['test'] == true) {
      test += _amount(p['amount']);
    } else if (!delivered.contains(p['order_id'])) {
      waiting += _amount(p['amount']);
    }
  }
  return (test: test, waiting: waiting);
}

/// Pour l'administrateur, avant de verser.
Future<double> pharmacyBalance(String pharmacyId) async {
  final db = FirebaseFirestore.instance;
  final ps = await db.collection('momo_payments').where('pharmacy_id', isEqualTo: pharmacyId).get();
  final os = await db.collection('orders').where('pharmacy_id', isEqualTo: pharmacyId).get();
  final ws = await db.collection('withdrawals').where('pharmacy_id', isEqualTo: pharmacyId).get();
  return pharmacyAvailable(ps.docs.map((d) => d.data()), deliveredOrderIds(os.docs), ws.docs.map((d) => d.data()),
      countPending: false);
}

/// Paiements MoMo de la pharmacie : écrits par le serveur seul.
Stream<List<Map<String, dynamic>>> pharmacyMomoPayments(String pharmacyId) => FirebaseFirestore.instance
    .collection('momo_payments')
    .where('pharmacy_id', isEqualTo: pharmacyId)
    .snapshots()
    .map((s) => [for (final d in s.docs) d.data()]);

Stream<List<Map<String, dynamic>>> pharmacyWithdrawals(String pharmacyId) => FirebaseFirestore.instance
    .collection('withdrawals')
    .where('pharmacy_id', isEqualTo: pharmacyId)
    .snapshots()
    .map((s) => [for (final d in s.docs) {...d.data(), 'doc_id': d.id}]);

/// Demande de retrait transmise à l'administrateur ; une seule en cours à la fois.
/// Renvoie false si une demande est déjà en attente.
Future<bool> requestPharmacyWithdrawal({
  required String pharmacyId,
  required double amount,
  required String operator,
  required String phone,
}) async {
  final db = FirebaseFirestore.instance;
  final lockRef = db.collection('withdrawal_locks').doc(pharmacyId);
  if ((await lockRef.get()).exists) return false;
  final wRef = db.collection('withdrawals').doc();
  final batch = db.batch();
  batch.set(wRef, {
    'pharmacy_id': pharmacyId,
    'amount': amount,
    'operator': operator,
    'phone': phone,
    'status': 'pending',
    'created_at': FieldValue.serverTimestamp(),
  });
  batch.set(lockRef, {'withdrawal_id': wRef.id, 'created_at': FieldValue.serverTimestamp()});
  await batch.commit();
  return true;
}
