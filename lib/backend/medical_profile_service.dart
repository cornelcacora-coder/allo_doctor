import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

/// Données médicales du patient (groupe sanguin, allergies, antécédents, traitements),
/// séparées du profil public `users` : lisibles seulement par le patient et les soignants.
class MedicalProfileService {
  static final _db = FirebaseFirestore.instance;

  static const medicalFields = [
    'bloodGroup',
    'blood_group',
    'groupe_sanguin',
    'allergies',
    'antecedents',
    'maladies',
    'traitements',
  ];

  static DocumentReference<Map<String, dynamic>> ref(String uid) =>
      _db.collection('medical_profiles').doc(uid);

  /// Profil `users` + fiche médicale, fusionnés (la fiche médicale l'emporte).
  static Stream<Map<String, dynamic>> mergedStream(String uid) {
    if (uid.isEmpty) return const Stream.empty();
    late StreamController<Map<String, dynamic>> ctrl;
    Map<String, dynamic> user = {};
    Map<String, dynamic> med = {};
    StreamSubscription? s1, s2;
    void emit() => ctrl.add({...user, ...med});
    ctrl = StreamController<Map<String, dynamic>>(
      onListen: () {
        s1 = _db.collection('users').doc(uid).snapshots().listen((d) {
          user = d.data() ?? {};
          emit();
        }, onError: (_) => emit());
        s2 = ref(uid).snapshots().listen((d) {
          med = d.data() ?? {};
          emit();
        }, onError: (_) => emit());
      },
      onCancel: () async {
        await s1?.cancel();
        await s2?.cancel();
      },
    );
    return ctrl.stream;
  }

  static Future<Map<String, dynamic>> getMerged(String uid) async {
    if (uid.isEmpty) return {};
    Map<String, dynamic> user = {};
    Map<String, dynamic> med = {};
    try {
      user = (await _db.collection('users').doc(uid).get()).data() ?? {};
    } catch (_) {}
    try {
      med = (await ref(uid).get()).data() ?? {};
    } catch (_) {}
    return {...user, ...med};
  }

  /// Déplace les anciennes données médicales du profil public vers la fiche médicale
  /// (appelé par le patient lui-même, seul autorisé à modifier son profil).
  static Future<void> migrateOwn(String uid) async {
    if (uid.isEmpty) return;
    try {
      final user = (await _db.collection('users').doc(uid).get()).data() ?? {};
      final found = {
        for (final f in medicalFields)
          if (user.containsKey(f)) f: user[f],
      };
      if (found.isEmpty) return;
      final current = (await ref(uid).get()).data() ?? {};
      final toCopy = <String, dynamic>{'patient_uid': uid};
      found.forEach((k, v) {
        if (v is List && current[k] is List) {
          toCopy[k] = FieldValue.arrayUnion(v);
        } else if (!current.containsKey(k)) {
          toCopy[k] = v;
        }
      });
      await ref(uid).set(toCopy, SetOptions(merge: true));
      await _db.collection('users').doc(uid).update({
        for (final f in found.keys) f: FieldValue.delete(),
      });
    } catch (_) {}
  }
}
