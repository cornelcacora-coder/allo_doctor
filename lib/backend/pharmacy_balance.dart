import 'package:cloud_firestore/cloud_firestore.dart';

/// Solde retirable d'une pharmacie : seules les ventes payées par Mobile Money.
/// Les espèces sont déjà entre les mains de la pharmacie (ou du livreur).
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

/// Pour la pharmacie : les demandes en attente sont déjà réservées sur le solde.
double pharmacyAvailable(
  Iterable<Map<String, dynamic>> transactions,
  Iterable<Map<String, dynamic>> withdrawals, {
  bool countPending = true,
}) {
  var total = 0.0;
  for (final t in transactions) {
    if (isMobileMoneySale(t)) total += _amount(t['amount'] ?? t['total_price']);
  }
  for (final w in withdrawals) {
    final s = (w['status'] ?? '').toString();
    final done = s == 'paid' || s == 'approved' || s == 'completed';
    if (done || (countPending && s == 'pending')) total -= _amount(w['amount']);
  }
  return total > 0 ? total : 0;
}

/// Pour l'administrateur, avant de verser.
Future<double> pharmacyBalance(String pharmacyId) async {
  final db = FirebaseFirestore.instance;
  final ts = await db.collection('transactions').where('pharmacy_id', isEqualTo: pharmacyId).get();
  final ws = await db.collection('withdrawals').where('pharmacy_id', isEqualTo: pharmacyId).get();
  return pharmacyAvailable(ts.docs.map((d) => d.data()), ws.docs.map((d) => d.data()), countPending: false);
}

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
