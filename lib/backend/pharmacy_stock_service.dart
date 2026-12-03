import 'package:cloud_firestore/cloud_firestore.dart';

/// Source unique du stock pharmacie : la collection `medicines` (champ `pharmacy_uid`).
class PharmacyStockService {
  static final _db = FirebaseFirestore.instance;

  static String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

  /// Retrouve le produit d'une pharmacie par identifiant, sinon par nom (sans tenir compte
  /// des majuscules ni des espaces).
  static Future<DocumentReference<Map<String, dynamic>>?> findProduct(
    String pharmacyId, {
    String? productId,
    String? name,
  }) async {
    if (pharmacyId.isEmpty) return null;
    if (productId != null && productId.isNotEmpty) {
      final doc = await _db.collection('medicines').doc(productId).get();
      if (doc.exists && (doc.data()?['pharmacy_uid'] ?? '') == pharmacyId) return doc.reference;
    }
    final target = _norm(name ?? '');
    if (target.isEmpty) return null;
    final snap = await _db.collection('medicines').where('pharmacy_uid', isEqualTo: pharmacyId).get();
    for (final d in snap.docs) {
      if (_norm((d.data()['name'] ?? '').toString()) == target) return d.reference;
    }
    return null;
  }

  static int _stockOf(Map<String, dynamic>? d) {
    final s = d?['stock'];
    if (s is num) return s.toInt();
    return int.tryParse((s ?? '').toString()) ?? 0;
  }

  /// Ajoute (delta > 0) ou retire (delta < 0) du stock de façon atomique.
  /// Retourne false si le produit est introuvable ou si le stock est insuffisant.
  static Future<bool> adjust(
    String pharmacyId, {
    String? productId,
    String? name,
    required int delta,
    // Écriture liée (la commande) : enregistrée avec le stock, ou pas du tout.
    void Function(Transaction tx)? alsoWrite,
  }) async {
    final ref = await findProduct(pharmacyId, productId: productId, name: name);
    if (ref == null) return false;
    return _db.runTransaction<bool>((tx) async {
      final snap = await tx.get(ref);
      final cur = _stockOf(snap.data());
      final next = cur + delta;
      if (next < 0) return false;
      tx.update(ref, {
        'stock': next,
        'is_in_stock': next > 0,
        'availability': next > 0 ? 'En Stock' : 'En Rupture',
        'updated_at': FieldValue.serverTimestamp(),
      });
      alsoWrite?.call(tx);
      return true;
    });
  }
}
