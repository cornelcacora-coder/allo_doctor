import 'package:cloud_firestore/cloud_firestore.dart';

import '/auth/firebase_auth/auth_util.dart';

/// Lien de soin médecin ↔ patient : c'est lui qui ouvre au médecin la fiche médicale,
/// les notes et l'historique d'un patient. Les règles Firestore ne l'acceptent que s'il
/// s'appuie sur un vrai rendez-vous entre ce médecin et ce patient.
class CareLinkService {
  static final _db = FirebaseFirestore.instance;

  static DocumentReference<Map<String, dynamic>> ref(String proUid, String patientUid) =>
      _db.collection('care_links').doc('${proUid}_$patientUid');

  /// Établissement du compte connecté : le compte établissement lui-même, ou celui du membre du personnel.
  static Future<String> myClinicId() async {
    final me = currentUserUid;
    if (me.isEmpty) return '';
    final u = (await _db.collection('users').doc(me).get()).data() ?? {};
    final role = (u['role'] ?? u['userCategory'] ?? '').toString();
    if (role == 'clinique') return me;
    return (u['clinic_id'] ?? '').toString();
  }

  /// Lien de soin établissement ↔ patient, accepté seulement s'il existe un séjour ou un
  /// rendez-vous de ce patient dans cet établissement.
  static Future<bool> ensureForClinic(String patientUid, {String? clinicId, String? episodeId}) async {
    final clinic = (clinicId != null && clinicId.isNotEmpty) ? clinicId : await myClinicId();
    if (clinic.isEmpty || patientUid.isEmpty) return false;
    final link = ref(clinic, patientUid);
    try {
      if ((await link.get()).exists) return true;
    } catch (_) {}
    String? epId = episodeId;
    String? apptId;
    if (epId == null) {
      try {
        final ep = await _db
            .collection('care_episodes')
            .where('clinic_id', isEqualTo: clinic)
            .where('patient_uid', isEqualTo: patientUid)
            .limit(1)
            .get();
        if (ep.docs.isNotEmpty) epId = ep.docs.first.id;
      } catch (_) {}
    }
    if (epId == null) {
      for (final clinicField in ['clinic_id', 'clinic_uid']) {
        for (final patientField in ['patient_id', 'patient_uid']) {
          try {
            final a = await _db
                .collection('appointments')
                .where(clinicField, isEqualTo: clinic)
                .where(patientField, isEqualTo: patientUid)
                .limit(1)
                .get();
            if (a.docs.isNotEmpty) apptId = a.docs.first.id;
          } catch (_) {}
          if (apptId != null) break;
        }
        if (apptId != null) break;
      }
    }
    if (epId == null && apptId == null) return false;
    try {
      await link.set({
        'pro_uid': clinic,
        'patient_uid': patientUid,
        if (epId != null) 'episode_id': epId,
        if (apptId != null) 'appointment_id': apptId,
        'created_by': currentUserUid,
        'created_at': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) {
      return false;
    }
  }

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
