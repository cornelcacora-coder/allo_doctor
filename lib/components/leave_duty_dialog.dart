import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '/auth/firebase_auth/auth_util.dart';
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
  final prefix = DossierRelayService.carePrefix((member?['role'] ?? '').toString());
  if (prefix != null) {
    if (!context.mounted) return false;
    final myName = (member?['user_name'] ?? '').toString().trim();
    return _ensureCareTransferred(
      context,
      prefix: prefix,
      clinicId: clinicId,
      serviceId: serviceId,
      userUid: userUid,
      userName: myName.isNotEmpty ? myName : currentUserDisplayName,
    );
  }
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

/// Infirmier / aide-soignant : ses patients (et ceux que personne en garde ne suit) doivent
/// être confiés à un collègue du même métier, en garde dans le même service.
Future<bool> _ensureCareTransferred(
  BuildContext context, {
  required String prefix,
  required String clinicId,
  required String serviceId,
  required String userUid,
  required String userName,
}) async {
  try {
    final db = FirebaseFirestore.instance;
    final episodes = (await db
            .collection('care_episodes')
            .where('clinic_id', isEqualTo: clinicId)
            .where('current_service_id', isEqualTo: serviceId)
            .where('status', isEqualTo: 'active')
            .get())
        .docs;
    final members = (await db
            .collection('establishment_memberships')
            .where('clinic_id', isEqualTo: clinicId)
            .where('service_id', isEqualTo: serviceId)
            .where('status', isEqualTo: 'active')
            .get())
        .docs
        .map((d) => d.data())
        .where((m) =>
            (m['user_uid'] ?? '') != userUid &&
            m['is_on_duty'] == true &&
            DossierRelayService.carePrefix((m['role'] ?? '').toString()) == prefix)
        .toList();
    final onDuty = members.map((m) => (m['user_uid'] ?? '').toString()).toSet();
    final mine = episodes.where((e) {
      final holder = (e.data()['${prefix}_uid'] ?? '').toString();
      return holder.isEmpty || holder == userUid || !onDuty.contains(holder);
    }).toList();
    if (mine.isEmpty) return true;
    if (!context.mounted) return false;

    Map<String, dynamic>? selected;
    final target = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Text('Vous avez encore ${mine.length} patient(s)',
              style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final e in mine)
                    Text('• ${e.data()['patient_name'] ?? 'Patient'}',
                        style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  if (members.isEmpty)
                    Text(
                      '⚠ Aucun collègue n\'est en garde dans votre service. Vous ne pouvez pas partir : '
                      'attendez sa prise de poste.',
                      style: GoogleFonts.outfit(
                          fontSize: 13, color: Colors.red.shade700, fontWeight: FontWeight.w600),
                    )
                  else ...[
                    Text('À quel collègue confiez-vous ces patients ?', style: GoogleFonts.outfit(fontSize: 13)),
                    for (final m in members)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                            selected == m ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                            color: _teal),
                        title: Text((m['user_name'] ?? 'Collègue').toString(),
                            style: GoogleFonts.outfit(fontSize: 14)),
                        subtitle: Text('🟢 En garde', style: GoogleFonts.outfit(fontSize: 12)),
                        onTap: () => setDlg(() => selected = m),
                      ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Rester en garde')),
            if (members.isNotEmpty)
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: _teal),
                onPressed: selected == null ? null : () => Navigator.pop(ctx, selected),
                child: const Text('Confier et quitter'),
              ),
          ],
        ),
      ),
    );
    if (target == null) return false;

    final toName = (target['user_name'] ?? 'Collègue').toString();
    await DossierRelayService.assignCare(
      prefix: prefix,
      clinicId: clinicId,
      episodes: mine,
      fromUid: userUid,
      fromName: userName,
      toUid: (target['user_uid'] ?? '').toString(),
      toName: toName,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${mine.length} patient(s) confié(s) à $toName le '
            '${DossierRelayService.formatWhen(DateTime.now())}.'),
        backgroundColor: _teal,
        duration: const Duration(seconds: 6),
      ));
    }
    return true;
  } on FirebaseException catch (e) {
    // En cas d'échec, on reste en garde.
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Impossible de confier les patients : ${e.message ?? e.code}'),
        backgroundColor: Colors.red.shade700,
      ));
    }
    return false;
  }
}

/// Sur la fiche patient : qui s'en occupe, confié par qui et quand.
class CareReferentLines extends StatelessWidget {
  const CareReferentLines({super.key, required this.episode});

  final Map<String, dynamic> episode;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (prefix, label) in const [('nurse', 'Infirmier(ère)'), ('aide', 'Aide-soignant(e)')])
          if ((episode['${prefix}_name'] ?? '').toString().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '📌 $label : ${episode['${prefix}_name']} (confié par ${episode['${prefix}_from_name'] ?? '—'}'
                '${episode['${prefix}_since'] is Timestamp ? ' le ${DossierRelayService.formatWhen((episode['${prefix}_since'] as Timestamp).toDate())}' : ''})',
                style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black87),
              ),
            ),
      ],
    );
  }
}
