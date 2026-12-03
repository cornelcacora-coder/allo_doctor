import 'package:cloud_firestore/cloud_firestore.dart';
import '/flutter_flow/buttons3d.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '/auth/firebase_auth/auth_util.dart';
import '/backend/establishment_service.dart';

/// « Prise en charge en cours » du patient : établissements et services qui le suivent,
/// et demandes d'accord de partage de dossier.
class ActiveCareEpisodesSection extends StatelessWidget {
  const ActiveCareEpisodesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = currentUserUid;
    if (uid.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('service_invitations')
              .where('patient_uid', isEqualTo: uid)
              .where('requires_patient_consent', isEqualTo: true)
              .where('patient_consent_status', isEqualTo: 'pending')
              .snapshots(),
          builder: (context, invSnap) {
            final pendingInvs = invSnap.data?.docs ?? [];
            if (pendingInvs.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 0.0),
              child: Column(
                children: pendingInvs.map((doc) {
                  final d = doc.data();
                  final fromClinic = (d['clinic_name'] as String?) ?? 'Établissement';
                  final targetClinic = (d['target_clinic_name'] as String?) ?? fromClinic;
                  final toService = (d['to_service_name'] as String?) ?? 'Service';
                  final type = (d['type'] as String?) ?? 'transfert';
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.amber.shade400),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '🔒 Accord requis ($type)',
                          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13.5, color: Colors.amber.shade900),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$fromClinic souhaite partager votre dossier avec $targetClinic · $toService.',
                          style: GoogleFonts.outfit(fontSize: 12, color: Colors.black87),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton3D(
                                onPressed: () => EstablishmentService.respondInvitationPatientConsent(
                                  invitationId: doc.id,
                                  allow: false,
                                  patientUid: uid,
                                ),
                                style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                                child: Text('Refuser', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton3D(
                                onPressed: () => EstablishmentService.respondInvitationPatientConsent(
                                  invitationId: doc.id,
                                  allow: true,
                                  patientUid: uid,
                                ),
                                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF007560)),
                                child: Text('Autoriser', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            );
          },
        ),
        StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('care_episodes')
          .where('patient_uid', isEqualTo: uid)
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData || snap.data!.docs.isEmpty) return const SizedBox.shrink();

        final episodes = snap.data!.docs.where((d) {
          final data = d.data() as Map<String, dynamic>? ?? {};
          final st = (data['status'] as String?) ?? '';
          return st == 'active' || st == 'pending_consent';
        }).toList()
          ..sort((a, b) {
            final da = (a.data() as Map<String, dynamic>? ?? {});
            final db = (b.data() as Map<String, dynamic>? ?? {});
            final ta = (da['created_at'] as Timestamp?)?.millisecondsSinceEpoch ??
                (da['opened_at'] as Timestamp?)?.millisecondsSinceEpoch ??
                0;
            final tb = (db['created_at'] as Timestamp?)?.millisecondsSinceEpoch ??
                (db['opened_at'] as Timestamp?)?.millisecondsSinceEpoch ??
                0;
            return tb.compareTo(ta);
          });

        if (episodes.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 0.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEBEE),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.local_hospital_rounded, color: Color(0xFFF44336), size: 16),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Prise en charge en cours',
                    style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF0D3328)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...episodes.map((doc) {
                final data = doc.data() as Map<String, dynamic>? ?? {};
                final clinicName = (data['clinic_name'] as String?) ?? 'Établissement';
                final serviceName = (data['current_service_name'] as String?) ??
                    (data['service_name'] as String?) ??
                    'Service';
                final motif = (data['motif'] as String?) ?? '';
                final mode = (data['access_mode'] as String?) ?? 'code';
                final status = (data['status'] as String?) ?? 'active';
                final isPending = status == 'pending_consent';
                final isUrgent = mode == 'urgence';

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isPending ? const Color(0xFFFFF8E1) : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isPending
                          ? const Color(0xFFF59E0B).withValues(alpha: 0.5)
                          : (isUrgent
                              ? const Color(0xFFF44336).withValues(alpha: 0.4)
                              : const Color(0xFFCBEFD9)),
                    ),
                    boxShadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 8, offset: Offset(0, 2))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: isPending
                                  ? const Color(0xFFFEF3C7)
                                  : (isUrgent ? const Color(0xFFFFEBEE) : const Color(0xFFEBF5FF)),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              isPending
                                  ? Icons.lock_clock_rounded
                                  : (isUrgent ? Icons.emergency_rounded : Icons.local_hospital_rounded),
                              color: isPending
                                  ? const Color(0xFFD97706)
                                  : (isUrgent ? const Color(0xFFF44336) : const Color(0xFF007560)),
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  clinicName,
                                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFF0D3328)),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Icon(Icons.medical_services_outlined, size: 12, color: Colors.grey.shade500),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        serviceName,
                                        style: GoogleFonts.outfit(fontSize: 11, color: Colors.grey.shade600),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                if (motif.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    motif,
                                    style: GoogleFonts.outfit(fontSize: 10.5, color: Colors.grey.shade500),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: isPending
                                  ? const Color(0xFFD97706)
                                  : (isUrgent ? const Color(0xFFF44336) : const Color(0xFF00A884)),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              isPending ? 'Accord requis' : (isUrgent ? 'Urgence' : 'En cours'),
                              style: GoogleFonts.outfit(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      if (isPending) ...[
                        const SizedBox(height: 10),
                        // Code rangé à part : lisible par le patient seul.
                        FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                          future: FirebaseFirestore.instance.collection('care_consent_codes').doc(doc.id).get(),
                          builder: (context, codeSnap) {
                            final accessCode = (codeSnap.data?.data()?['code'] as String?) ?? '';
                            if (accessCode.isEmpty) return const SizedBox.shrink();
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                'Code d\'accès à communiquer à l\'accueil : $accessCode',
                                style: GoogleFonts.outfit(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF92400E),
                                ),
                              ),
                            );
                          },
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton3D(
                                onPressed: () => EstablishmentService.respondCareEpisodeConsent(
                                  episodeId: doc.id,
                                  accept: false,
                                  patientUid: uid,
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFFC62828),
                                  side: const BorderSide(color: Color(0xFFC62828)),
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                child: Text('Refuser', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton3D(
                                onPressed: () => EstablishmentService.respondCareEpisodeConsent(
                                  episodeId: doc.id,
                                  accept: true,
                                  patientUid: uid,
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF00A884),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  elevation: 0,
                                ),
                                child: Text('Autoriser l\'accès', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    ),
      ],
    );
  }
}

/// Rappel discret sur l'accueil : visible seulement s'il y a un accord à donner, renvoie vers le profil.
class PendingConsentReminder extends StatelessWidget {
  const PendingConsentReminder({super.key, required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final uid = currentUserUid;
    if (uid.isEmpty) return const SizedBox.shrink();
    final db = FirebaseFirestore.instance;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db
          .collection('service_invitations')
          .where('patient_uid', isEqualTo: uid)
          .where('requires_patient_consent', isEqualTo: true)
          .where('patient_consent_status', isEqualTo: 'pending')
          .snapshots(),
      builder: (context, invSnap) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: db
            .collection('care_episodes')
            .where('patient_uid', isEqualTo: uid)
            .where('status', isEqualTo: 'pending_consent')
            .snapshots(),
        builder: (context, epSnap) {
          final count = (invSnap.data?.docs.length ?? 0) + (epSnap.data?.docs.length ?? 0);
          if (count == 0) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Material(
              color: const Color(0xFFFFF8E1),
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onOpen,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.lock_clock_rounded, color: Color(0xFFD97706), size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          count == 1
                              ? 'Accord requis : un établissement demande l\'accès à votre dossier.'
                              : 'Accord requis : $count demandes d\'accès à votre dossier.',
                          style: GoogleFonts.outfit(
                              fontSize: 12.5, fontWeight: FontWeight.w600, color: const Color(0xFF92400E)),
                        ),
                      ),
                      Text('Voir',
                          style: GoogleFonts.outfit(
                              fontSize: 12.5, fontWeight: FontWeight.w700, color: const Color(0xFFB45309))),
                      const Icon(Icons.chevron_right_rounded, color: Color(0xFFB45309), size: 20),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
