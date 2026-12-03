import 'package:cloud_firestore/cloud_firestore.dart';

/// Tarif du médecin pour un mode de consultation (`teleconsultation`, `domicile`, `cabinet`),
/// ou null s'il n'est pas renseigné.
/// Le tarif du cabinet est enregistré sous `feeClinic` (profil) ou `feeCabinet` (accueil).
int? doctorFee(Map<String, dynamic>? data, String mode) {
  final keys = switch (mode) {
    'teleconsultation' => const ['feeTeleconsult', 'fee_teleconsult'],
    'domicile' => const ['feeHome', 'fee_home'],
    _ => const ['feeClinic', 'feeCabinet', 'consultation_price'],
  };
  for (final key in keys) {
    final value = int.tryParse((data?[key] ?? '').toString().replaceAll(RegExp(r'[^0-9]'), ''));
    if (value != null && value > 0) return value;
  }
  return null;
}

/// Fiche du médecin avec ses tarifs : le compte (`users`) l'emporte sur la fiche publique.
Future<Map<String, dynamic>> loadDoctorFees(String doctorId) async {
  final data = <String, dynamic>{};
  for (final collection in const ['practitioners', 'users']) {
    try {
      final doc = await FirebaseFirestore.instance.collection(collection).doc(doctorId).get();
      (doc.data() ?? const <String, dynamic>{}).forEach((key, value) {
        if (value != null && value.toString().trim().isNotEmpty) data[key] = value;
      });
    } catch (_) {
      // Lecture refusée ou hors ligne : on garde ce qui a été lu.
    }
  }
  return data;
}
