import 'package:cloud_firestore/cloud_firestore.dart';

/// Service centralisant l'annuaire des pharmacies réelles inscrites sur la plateforme.
class PharmacyDirectoryService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Plus aucune pharmacie statique / exemple : seules les vraies pharmacies s'affichent
  static final List<Map<String, dynamic>> defaultPharmacies = [];

  /// Méthode conservée pour compatibilité d'appel, n'insère plus aucun faux exemple
  static Future<void> seedDefaultPharmaciesIfEmpty() async {
    // Ne peuple rien : les pharmacies doivent être créées par les utilisateurs
    return;
  }

  /// Une pharmacie n'apparaît aux patients qu'une fois vérifiée par l'administrateur
  /// (les pharmacies inscrites avant la vérification n'ont pas ce champ et restent visibles).
  static bool isListed(Map<String, dynamic> d) =>
      !const ['pending', 'rejected'].contains(d['verification_status']);

  /// Extrait le meilleur nom disponible dans un document pharmacie ou user
  static String _extractName(Map<String, dynamic> d) {
    return ((d['name'] as String?)?.trim().isNotEmpty == true
            ? d['name'] as String
            : null) ??
        ((d['pharmacy_name'] as String?)?.trim().isNotEmpty == true
            ? d['pharmacy_name'] as String
            : null) ??
        ((d['display_name'] as String?)?.trim().isNotEmpty == true
            ? d['display_name'] as String
            : null) ??
        ((d['nom'] as String?)?.trim().isNotEmpty == true
            ? d['nom'] as String
            : null) ??
        ((d['title'] as String?)?.trim().isNotEmpty == true
            ? d['title'] as String
            : null) ??
        '';
  }

  /// Récupère la liste complète et dédupliquée des pharmacies réelles disponibles
  static Future<List<Map<String, dynamic>>> getMergedPharmacies() async {
    final Map<String, Map<String, dynamic>> map = {};

    // 1. Charger depuis Firestore collection 'pharmacies' (exclure les anciens mocks)
    try {
      final snap = await _firestore.collection('pharmacies').get();
      // Charger les users pharmacie en même temps pour enrichir les noms
      final userUids = snap.docs.map((d) => d.id).toList();
      Map<String, Map<String, dynamic>> usersData = {};
      if (userUids.isNotEmpty) {
        try {
          // Lire les users en batch par paquets de 10 (limite whereIn Firestore)
          for (int i = 0; i < userUids.length; i += 10) {
            final chunk = userUids.sublist(i, i + 10 > userUids.length ? userUids.length : i + 10);
            final uSnap = await _firestore.collection('users').where(FieldPath.documentId, whereIn: chunk).where('role', whereIn: ['pharmacie', 'pharmacy', 'Pharmacie', 'pharmacien']).get();
            for (final u in uSnap.docs) {
              usersData[u.id] = u.data();
            }
          }
        } catch (_) {}
      }

      for (final doc in snap.docs) {
        if (doc.id.startsWith('pharma_')) continue; // Ignore les anciens mocks
        final d = doc.data();
        if (!isListed(d)) continue; // Pharmacie pas encore vérifiée
        final uData = usersData[doc.id] ?? {};
        // Priorité : éviter le générique 'Pharmacie' si users a un vrai nom
        String name = _extractName(d);
        final uName = _extractName(uData);
        if ((name.isEmpty || name.toLowerCase() == 'pharmacie') && uName.isNotEmpty) {
          name = uName;
        }
        if (name.isEmpty) continue; // Skip si aucun nom trouvable
        map[doc.id] = {
          'id': doc.id,
          'name': name,
          'address': (d['address'] as String?) ?? (d['city'] as String?) ?? (uData['city'] as String?) ?? 'Brazzaville',
          'city': (d['city'] as String?) ?? (uData['city'] as String?) ?? 'Brazzaville',
          'phone_number': (d['phone_number'] as String?) ?? (d['phone'] as String?) ?? (uData['phone'] as String?) ?? '',
          'phone': (d['phone'] as String?) ?? (d['phone_number'] as String?) ?? (uData['phone'] as String?) ?? '',
          'is_guard': (d['is_guard'] as bool?) ?? false,
          'is_open': (d['is_open'] as bool?) ?? true,
          'is_available': (d['is_available'] as bool?) ?? true,
          'guard_hours': (d['guard_hours'] as String?) ?? (d['hours'] as String?) ?? '08h - 20h',
          'hours': (d['hours'] as String?) ?? (d['guard_hours'] as String?) ?? '08h - 20h',
          'photo_url': (d['photo_url'] as String?) ?? (uData['photo_url'] as String?) ?? (uData['photoUrl'] as String?) ?? '',
        };
      }
    } catch (_) {}

    // 2. Charger depuis Firestore collection 'users' où role est pharmacie
    try {
      final userSnap = await _firestore
          .collection('users')
          .where('role', whereIn: ['pharmacie', 'pharmacy', 'Pharmacie', 'pharmacien'])
          .get();
      for (final doc in userSnap.docs) {
        if (map.containsKey(doc.id)) continue;
        final d = doc.data();
        final name = _extractName(d);
        if (name.isEmpty) continue;
        map[doc.id] = {
          'id': doc.id,
          'name': name,
          'address': (d['address'] as String?) ?? (d['city'] as String?) ?? (d['ville'] as String?) ?? 'Brazzaville',
          'city': (d['city'] as String?) ?? (d['ville'] as String?) ?? 'Brazzaville',
          'phone_number': (d['phone'] as String?) ?? (d['telephone'] as String?) ?? '',
          'phone': (d['phone'] as String?) ?? (d['telephone'] as String?) ?? '',
          'is_guard': (d['is_guard'] as bool?) ?? false,
          'is_open': (d['is_open'] as bool?) ?? true,
          'is_available': (d['is_available'] as bool?) ?? true,
          'guard_hours': '08h00 - 20h00',
          'hours': '08h00 - 20h00',
          'photo_url': (d['photo_url'] as String?) ?? (d['photoUrl'] as String?) ?? '',
        };
      }
    } catch (_) {}

    return map.values.toList();
  }
}
