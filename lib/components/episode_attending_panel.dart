import 'package:cloud_firestore/cloud_firestore.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '/auth/firebase_auth/auth_util.dart';
import '/backend/dossier_relay_service.dart';

const _teal = Color(0xFF007560);

/// Bandeau « médecin titulaire » d'un dossier de service, avec les actions permises :
/// prendre en charge, ouvrir, passer le relais, saisir un code de relais, réattribuer.
class EpisodeAttendingPanel extends StatelessWidget {
  const EpisodeAttendingPanel({
    super.key,
    required this.episodeId,
    required this.episode,
    required this.clinicId,
    required this.serviceId,
    required this.role,
    required this.onOpenDossier,
    this.showOpenDossier = true,
  });

  final String episodeId;
  final Map<String, dynamic> episode;
  final String clinicId;
  final String serviceId;
  final String role;
  final VoidCallback onOpenDossier;
  final bool showOpenDossier;

  String get _me => currentUserUid;
  String get _myName => currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Médecin';
  String get _attendingUid => (episode['attending_uid'] as String?) ?? '';
  String get _attendingName => (episode['attending_name'] as String?) ?? '';
  Map<String, dynamic>? get _pending => (episode['pending_handover'] as Map?)?.cast<String, dynamic>();
  bool get _isOwner => _me == clinicId;
  bool get _isChief => role.toLowerCase() == 'chef_service';
  bool get _canHold => DossierRelayService.canHoldDossier(role);

  /// Seul le titulaire travaille sur le dossier (le chef de service garde la main pour les urgences).
  static bool canWorkOn(Map<String, dynamic> episode, String serviceId, String role) {
    if ((episode['current_service_id'] as String?) != serviceId) return true;
    return (episode['attending_uid'] as String?) == currentUserUid || role.toLowerCase() == 'chef_service';
  }

  @override
  Widget build(BuildContext context) {
    final isPrimary = (episode['current_service_id'] as String?) == serviceId;
    if (!isPrimary) {
      return _button(context, 'Dossier (avis)', Icons.folder_shared_outlined, onOpenDossier, filled: false);
    }

    final pending = _pending;
    final pendingExpiry = (pending?['expires_at'] as Timestamp?)?.toDate();
    final pendingActive = pending != null && pendingExpiry != null && DateTime.now().isBefore(pendingExpiry);
    final iAmAttending = _attendingUid.isNotEmpty && _attendingUid == _me;
    final since = (episode['attending_since'] as Timestamp?)?.toDate();
    final from = (episode['handover_from_name'] ?? '').toString();

    final actions = <Widget>[
      if (_attendingUid.isEmpty && _canHold)
        _button(context, 'Prendre en charge', Icons.how_to_reg_rounded, () => _claim(context)),
      if (iAmAttending) ...[
        if (showOpenDossier) _button(context, 'Ouvrir le dossier', Icons.folder_shared_outlined, onOpenDossier),
        if (pendingActive)
          _button(context, 'Annuler le relais', Icons.undo_rounded, () => _cancel(context), filled: false)
        else
          _button(context, 'Attribuer à un collègue', Icons.swap_horiz_rounded, () => _startHandover(context), filled: false),
      ],
      if (pendingActive && pending['to_uid'] == _me)
        _button(context, 'Saisir le code de relais', Icons.key_rounded, () => _accept(context), color: Colors.orange.shade800),
      if ((_isChief || _isOwner) && !iAmAttending)
        _button(context, 'Réattribuer', Icons.manage_accounts_rounded, () => _forceReassign(context),
            filled: false, color: Colors.red.shade700),
    ];

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: iAmAttending ? const Color(0xFFE6F4F1) : const Color(0xFFF7F9FA),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: iAmAttending ? _teal : Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _attendingUid.isEmpty
                ? '🔓 Aucun médecin titulaire'
                : iAmAttending
                    ? '👨‍⚕️ Vous êtes le médecin titulaire${since != null ? ' depuis ${DateFormat('HH:mm').format(since)}' : ''}'
                    : '👨‍⚕️ Titulaire : $_attendingName',
            style: GoogleFonts.outfit(fontSize: 12.5, fontWeight: FontWeight.bold, color: _teal),
          ),
          if (from.isNotEmpty && _attendingUid.isNotEmpty && since != null)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                '📌 Patient transmis par $from à ${iAmAttending ? 'vous' : _attendingName} le ${DossierRelayService.formatWhen(since)}',
                style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black87),
              ),
            ),
          if (pendingActive)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                '🔁 Relais en cours vers ${pending['to_name']} — code valable jusqu\'à ${DateFormat('HH:mm').format(pendingExpiry)}',
                style: GoogleFonts.outfit(fontSize: 12, color: Colors.orange.shade900),
              ),
            ),
          if (!iAmAttending && _attendingUid.isNotEmpty && actions.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                'Seul le médecin titulaire peut travailler sur ce dossier.',
                style: GoogleFonts.outfit(fontSize: 11.5, color: Colors.grey.shade700),
              ),
            ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: actions),
          ],
        ],
      ),
    );
  }

  Widget _button(BuildContext context, String label, IconData icon, VoidCallback onTap,
      {bool filled = true, Color color = _teal}) {
    final text = Text(label, style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold));
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
    return filled
        ? ElevatedButton3D.icon(
            onPressed: onTap,
            icon: Icon(icon, size: 16),
            label: text,
            style: ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white, shape: shape),
          )
        : OutlinedButton3D.icon(
            onPressed: onTap,
            icon: Icon(icon, size: 16),
            label: text,
            style: OutlinedButton.styleFrom(foregroundColor: color, side: BorderSide(color: color), shape: shape),
          );
  }

  void _toast(BuildContext context, String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? Colors.red.shade700 : _teal,
    ));
  }

  String _errorText(Object e) => e is StateError ? e.message : 'Erreur : $e';

  Future<void> _claim(BuildContext context) async {
    try {
      await DossierRelayService.claim(episodeId: episodeId, episode: episode, uid: _me, name: _myName);
      if (context.mounted) _toast(context, 'Vous êtes désormais le médecin titulaire de ce dossier.');
    } catch (e) {
      if (context.mounted) _toast(context, _errorText(e), error: true);
    }
  }

  Future<void> _cancel(BuildContext context) async {
    try {
      await DossierRelayService.cancelHandover(episodeId);
      if (context.mounted) _toast(context, 'Relais annulé : vous restez titulaire.');
    } catch (e) {
      if (context.mounted) _toast(context, _errorText(e), error: true);
    }
  }

  Future<Map<String, dynamic>?> _pickDoctor(BuildContext context,
      {required String title, required bool onDutyOnly, TextEditingController? reasonCtrl}) async {
    final doctors = await DossierRelayService.serviceDoctors(
      clinicId: clinicId,
      serviceId: serviceId,
      excludeUid: onDutyOnly ? _me : _attendingUid,
    );
    final eligible = onDutyOnly ? doctors.where((d) => d['is_on_duty'] == true).toList() : doctors;
    if (!context.mounted) return null;
    if (eligible.isEmpty) {
      _toast(
        context,
        onDutyOnly
            ? 'Aucun autre médecin de votre service n\'est en garde. Attendez la prise de poste de votre relève.'
            : 'Aucun autre médecin actif dans ce service.',
        error: true,
      );
      return null;
    }
    Map<String, dynamic>? selected;
    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Text3D(child: Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16))),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ...eligible.map((d) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        selected: selected?['user_uid'] == d['user_uid'],
                        selectedColor: _teal,
                        leading: Icon(selected?['user_uid'] == d['user_uid']
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked),
                        onTap: () => setDlg(() => selected = d),
                        title: Text((d['user_name'] ?? 'Médecin').toString(), style: GoogleFonts.outfit(fontSize: 14)),
                        subtitle: Text(
                          d['is_on_duty'] == true ? '🟢 En garde' : '⚪ Hors garde',
                          style: GoogleFonts.outfit(fontSize: 12),
                        ),
                      )),
                  if (reasonCtrl != null)
                    Field3D(child: TextField(
                      controller: reasonCtrl,
                      decoration: const InputDecoration(labelText: 'Motif (obligatoire)'),
                    )),
                ],
              ),
            ),
          ),
          actions: [
            TextButton3D(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
            ElevatedButton3D(
              style: ElevatedButton.styleFrom(backgroundColor: _teal, foregroundColor: Colors.white),
              onPressed: () {
                if (selected == null) return;
                if (reasonCtrl != null && reasonCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx, selected);
              },
              child: const Text('Confirmer'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _startHandover(BuildContext context) async {
    final target = await _pickDoctor(context, title: 'Attribuer le patient à…', onDutyOnly: true);
    if (target == null || !context.mounted) return;
    final toName = (target['user_name'] ?? 'Médecin').toString();
    try {
      final code = await DossierRelayService.startHandover(
        episodeId: episodeId,
        episode: episode,
        fromUid: _me,
        fromName: _myName,
        toUid: target['user_uid'] as String,
        toName: toName,
      );
      if (!context.mounted) return;
      await showDialog3D<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Text3D(child: Text('Code de relais', style: GoogleFonts.outfit(fontWeight: FontWeight.bold))),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Communiquez ce code à $toName, en personne ou par téléphone :',
                  textAlign: TextAlign.center, style: GoogleFonts.outfit(fontSize: 14)),
              const SizedBox(height: 16),
              SelectableText(
                code,
                style: GoogleFonts.robotoMono(fontSize: 34, fontWeight: FontWeight.bold, letterSpacing: 6, color: _teal),
              ),
              const SizedBox(height: 12),
              Text(
                'Valable ${DossierRelayService.codeValidity.inMinutes} minutes, une seule fois, et uniquement pour $toName. '
                'Il ne sera plus affiché après fermeture de cette fenêtre.',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade700),
              ),
            ],
          ),
          actions: [
            TextButton3D.icon(
              onPressed: () => Clipboard.setData(ClipboardData(text: code)),
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text('Copier'),
            ),
            ElevatedButton3D(
              style: ElevatedButton.styleFrom(backgroundColor: _teal, foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Fermer'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (context.mounted) _toast(context, _errorText(e), error: true);
    }
  }

  Future<void> _accept(BuildContext context) async {
    final ctrl = TextEditingController();
    final code = await showDialog3D<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text3D(child: Text('Prendre le relais', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Saisissez le code communiqué par ${_pending?['from_name'] ?? 'le médecin titulaire'}. '
              'Le responsable de l\'établissement sera informé de votre accès au dossier.',
              style: GoogleFonts.outfit(fontSize: 13),
            ),
            const SizedBox(height: 12),
            Field3D(child: TextField(
              controller: ctrl,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              maxLength: 6,
              style: GoogleFonts.robotoMono(fontSize: 22, letterSpacing: 4),
              decoration: const InputDecoration(labelText: 'Code de relais', border: OutlineInputBorder()),
              onSubmitted: (v) => Navigator.pop(ctx, v),
            )),
          ],
        ),
        actions: [
          TextButton3D(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          ElevatedButton3D(
            style: ElevatedButton.styleFrom(backgroundColor: _teal, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Valider'),
          ),
        ],
      ),
    );
    if (code == null || code.trim().isEmpty || !context.mounted) return;
    try {
      await DossierRelayService.acceptHandover(
        episodeId: episodeId,
        episode: episode,
        code: code,
        uid: _me,
        name: _myName,
      );
      if (!context.mounted) return;
      _toast(context, 'Relais pris : vous êtes le médecin titulaire. Le responsable a été notifié.');
      onOpenDossier();
    } catch (e) {
      if (context.mounted) _toast(context, _errorText(e), error: true);
    }
  }

  Future<void> _forceReassign(BuildContext context) async {
    final reasonCtrl = TextEditingController();
    final target = await _pickDoctor(
      context,
      title: 'Réattribuer le dossier à…',
      onDutyOnly: false,
      reasonCtrl: reasonCtrl,
    );
    if (target == null || !context.mounted) return;
    try {
      await DossierRelayService.forceReassign(
        episodeId: episodeId,
        episode: episode,
        toUid: target['user_uid'] as String,
        toName: (target['user_name'] ?? 'Médecin').toString(),
        reason: reasonCtrl.text,
        actorUid: _me,
        actorName: _isOwner ? 'Le responsable de l\'établissement' : _myName,
      );
      if (context.mounted) _toast(context, 'Dossier réattribué. L\'opération est inscrite au journal d\'accès.');
    } catch (e) {
      if (context.mounted) _toast(context, _errorText(e), error: true);
    }
  }
}
