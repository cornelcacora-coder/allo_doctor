import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '/backend/dossier_relay_service.dart';
import '/components/episode_attending_panel.dart';

const _teal = Color(0xFF007560);

/// Avant de quitter sa garde : chaque patient dont on est titulaire doit être attribué à un
/// collègue disponible du même service. Renvoie true si l'on peut quitter.
Future<bool> ensureDossiersTransferred(
  BuildContext context, {
  required String clinicId,
  required String userUid,
}) async {
  final member = (await FirebaseFirestore.instance
          .collection('establishment_memberships')
          .doc('${clinicId}_$userUid')
          .get())
      .data();
  final serviceId = (member?['service_id'] ?? '').toString();
  if (serviceId.isEmpty) return true;
  final query = DossierRelayService.heldEpisodes(clinicId: clinicId, serviceId: serviceId, uid: userUid);
  final held = (await query.get()).docs;
  if (held.isEmpty) return true;
  final colleagues = await DossierRelayService.serviceDoctors(
    clinicId: clinicId,
    serviceId: serviceId,
    excludeUid: userUid,
  );
  if (!context.mounted) return false;
  return await showDialog<bool>(
        context: context,
        builder: (_) => _LeaveDutyDialog(
          clinicId: clinicId,
          serviceId: serviceId,
          role: (member?['role'] ?? 'medecin').toString(),
          stream: query.snapshots(),
          initial: held,
          someoneAvailable: colleagues.any((c) => c['is_on_duty'] == true),
        ),
      ) ??
      false;
}

class _LeaveDutyDialog extends StatefulWidget {
  const _LeaveDutyDialog({
    required this.clinicId,
    required this.serviceId,
    required this.role,
    required this.stream,
    required this.initial,
    required this.someoneAvailable,
  });

  final String clinicId;
  final String serviceId;
  final String role;
  final Stream<QuerySnapshot<Map<String, dynamic>>> stream;
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> initial;
  final bool someoneAvailable;

  @override
  State<_LeaveDutyDialog> createState() => _LeaveDutyDialogState();
}

class _LeaveDutyDialogState extends State<_LeaveDutyDialog> {
  late final Map<String, String> _patients = {
    for (final d in widget.initial) d.id: (d.data()['patient_name'] ?? 'Patient').toString(),
  };
  final Map<String, Future<DocumentSnapshot<Map<String, dynamic>>>> _after = {};

  /// « Patient → attribué à X le … » pour un dossier qui n'est plus à moi.
  Widget _transferred(String episodeId, String patient) {
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: _after.putIfAbsent(
          episodeId, () => FirebaseFirestore.instance.collection('care_episodes').doc(episodeId).get()),
      builder: (context, snap) {
        final data = snap.data?.data();
        final to = (data?['attending_name'] ?? '').toString();
        final at = (data?['attending_since'] as Timestamp?)?.toDate();
        final text = data == null
            ? '$patient : transmis'
            : to.isEmpty
                ? '$patient : n\'est plus dans votre service'
                : '$patient → attribué à $to${at == null ? '' : ' le ${DossierRelayService.formatWhen(at)}'}';
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text('✅ $text', style: GoogleFonts.outfit(fontSize: 13, color: _teal, fontWeight: FontWeight.w600)),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: widget.stream,
      builder: (context, snap) {
        final held = snap.data?.docs ?? widget.initial;
        for (final d in held) {
          _patients[d.id] = (d.data()['patient_name'] ?? 'Patient').toString();
          _after.remove(d.id);
        }
        final heldIds = held.map((d) => d.id).toSet();
        final done = _patients.entries.where((e) => !heldIds.contains(e.key)).toList();
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Text(
            held.isEmpty ? 'Patients transmis' : 'Vous avez encore ${held.length} patient(s)',
            style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (held.isNotEmpty) ...[
                    Text(
                      'Avant de quitter votre garde, attribuez chaque patient à un collègue disponible '
                      'de votre service. Le collègue saisit le code de relais pour l\'accepter.',
                      style: GoogleFonts.outfit(fontSize: 13),
                    ),
                    if (!widget.someoneAvailable)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          '⚠ Aucun collègue n\'est en garde dans votre service. Attendez sa prise de poste.',
                          style: GoogleFonts.outfit(
                              fontSize: 13, color: Colors.red.shade700, fontWeight: FontWeight.w600),
                        ),
                      ),
                    const SizedBox(height: 10),
                  ],
                  for (final e in done) _transferred(e.key, e.value),
                  for (final d in held) ...[
                    Text(_patients[d.id]!, style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold)),
                    EpisodeAttendingPanel(
                      key: ValueKey(d.id),
                      episodeId: d.id,
                      episode: d.data(),
                      clinicId: widget.clinicId,
                      serviceId: widget.serviceId,
                      role: widget.role,
                      showOpenDossier: false,
                      onOpenDossier: () {},
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Rester en garde'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _teal),
              onPressed: held.isEmpty ? () => Navigator.pop(context, true) : null,
              child: const Text('Quitter ma garde'),
            ),
          ],
        );
      },
    );
  }
}
