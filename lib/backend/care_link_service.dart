import 'package:cloud_firestore/cloud_firestore.dart';

import '/auth/firebase_auth/auth_util.dart';

/// Lien de soin médecin ↔ patient : c'est lui qui ouvre au médecin la fiche médicale,
/// les notes et l'historique d'un patient. Les règles Firestore ne l'acceptent que s'il
/// s'appuie sur un vrai rendez-vous entre ce médecin et ce patient.
class CareLinkService {
  static final _db = FirebaseFirestore.instance;

  static DocumentReference<Map<String, dynamic>> ref(String proUid, String patientUid) =>
      _db.collection('care_links').doc('${proUid}_$patientUid');

  /// Crée (si besoin) le lien du médecin connecté avec ce patient. Retourne false
  /// s'il n'existe aucun rendez-vous entre eux.
  static Future<bool> ensureForDoctor(String patientUid) async {
    final me = currentUserUid;
    if (me.isEmpty || patientUid.isEmpty || me == patientUid) return false;
    final link = ref(me, patientUid);
    try {
      if ((await link.get()).exists) return true;
    } catch (_) {}
    String? apptId;
    for (final doctorField in ['doctor_id', 'doctor_uid']) {
      for (final patientField in ['patient_id', 'patient_uid']) {
        try {
          final snap = await _db
              .collection('appointments')
              .where(doctorField, isEqualTo: me)
              .where(patientField, isEqualTo: patientUid)
              .limit(1)
              .get();
          if (snap.docs.isNotEmpty) {
            apptId = snap.docs.first.id;
            break;
          }
        } catch (_) {}
      }
      if (apptId != null) break;
    }
    if (apptId == null) return false;
    try {
      await link.set({
        'pro_uid': me,
        'patient_uid': patientUid,
        'appointment_id': apptId,
        'created_at': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) {
      return false;
    }
  }
}
