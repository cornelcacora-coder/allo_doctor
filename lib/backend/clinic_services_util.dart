import 'package:cloud_firestore/cloud_firestore.dart';

/// Services qu'un patient peut choisir : l'accueil et la caisse ne reçoivent pas de rendez-vous.
bool isBookableClinicService(Map<String, dynamic> data) {
  final type = (data['type'] ?? data['code'] ?? '').toString().toLowerCase();
  final name = (data['name'] ?? '').toString().toLowerCase();
  return type != 'administration' && type != 'caisse' && !name.contains('accueil') && !name.contains('caisse');
}

Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> bookableClinicServices(String clinicId) =>
    FirebaseFirestore.instance
        .collection('clinics')
        .doc(clinicId)
        .collection('services')
        .orderBy('name')
        .snapshots()
        .map((s) => s.docs.where((d) => isBookableClinicService(d.data())).toList());
