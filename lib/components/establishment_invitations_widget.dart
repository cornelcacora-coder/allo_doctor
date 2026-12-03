import 'package:cloud_firestore/cloud_firestore.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/establishment_service.dart';

/// Bandeau de notifications d'invitations d'établissement.
/// À inclure dans home_doctor_widget.dart (et tout autre espace soignant).
/// S'affiche seulement s'il y a au moins une invitation en attente.
class EstablishmentInvitationsWidget extends StatelessWidget {
  const EstablishmentInvitationsWidget({super.key});

  String _digitsOnly(String s) => s.replaceAll(RegExp(r'[^0-9]'), '');

  bool _phonesMatch(String a, String b) {
    final da = _digitsOnly(a);
    final db = _digitsOnly(b);
    if (da.length < 7 || db.length < 7) return false;
    if (da == db) return true;
    final tailA = da.length > 9 ? da.substring(da.length - 9) : da;
    final tailB = db.length > 9 ? db.substring(db.length - 9) : db;
    return tailA == tailB;
  }

  @override
  Widget build(BuildContext context) {
    final uid = currentUserUid;
    if (uid.isEmpty) return const SizedBox.shrink();

    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: FirebaseFirestore.instance.collection('users').doc(uid).get(),
      builder: (context, userSnap) {
        final uData = userSnap.data?.data() ?? {};
        final userPhone = ((uData['phone_number'] ?? uData['phone']) as String?)?.trim() ?? '';
        final userName = ((uData['display_name'] ?? uData['displayName']) as String?)?.trim() ??
            currentUserDisplayName.trim();

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('establishment_invitations')
              .where('status', isEqualTo: 'pending')
              .where('user_uid', whereIn: ['', uid])
              .snapshots(),
          builder: (context, snap) {
            final docs = snap.data?.docs ?? [];
            final matched = docs.where((doc) {
              final d = doc.data();
              final invUid = (d['user_uid'] as String?)?.trim() ?? '';
              if (invUid.isNotEmpty && invUid == uid) return true;

              final invPhone = (d['phone'] as String?)?.trim() ?? '';
              if (userPhone.isNotEmpty && invPhone.isNotEmpty && _phonesMatch(userPhone, invPhone)) {
                return true;
              }

              // Fallback par nom exact (si l'UID n'était pas encore lié)
              final invName = (d['member_name'] as String?)?.trim().toLowerCase() ?? '';
              if (invUid.isEmpty && userName.isNotEmpty && invName.isNotEmpty && invName == userName.toLowerCase()) {
                return true;
              }
              return false;
            }).toList();

            return _buildList(context, matched, uid);
          },
        );
      },
    );
  }

  Widget _buildList(
    BuildContext context,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> invites,
    String uid,
  ) {
    if (invites.isEmpty) return const SizedBox.shrink();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: invites.map((doc) {
        final d = doc.data();
        final clinicName = (d['clinic_name'] as String?) ?? 'Établissement';
        final serviceName = (d['service_name'] as String?) ?? 'Service';
        final role = (d['role'] as String?) ?? 'medecin';
        final roleLabel = EstablishmentService.getRoleLabel(role);

        return _InviteBanner(
          key: ValueKey(doc.id),
          invitationId: doc.id,
          clinicName: clinicName,
          serviceName: serviceName,
          roleLabel: roleLabel,
          userUid: uid,
        );
      }).toList(),
    );
  }
}

class _InviteBanner extends StatefulWidget {
  const _InviteBanner({
    super.key,
    required this.invitationId,
    required this.clinicName,
    required this.serviceName,
    required this.roleLabel,
    required this.userUid,
  });

  final String invitationId;
  final String clinicName;
  final String serviceName;
  final String roleLabel;
  final String userUid;

  @override
  State<_InviteBanner> createState() => _InviteBannerState();
}

class _InviteBannerState extends State<_InviteBanner> {
  bool _loading = false;

  Future<void> _accept() async {
    setState(() => _loading = true);
    try {
      await EstablishmentService.acceptInvitation(widget.invitationId, widget.userUid);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            '✅ Vous avez rejoint ${widget.clinicName} — ${widget.serviceName}',
          ),
          backgroundColor: const Color(0xFF007560),
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Erreur : $e'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _reject() async {
    final confirm = await showDialog3D<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text3D(child: Text('Refuser l\'invitation', style: GoogleFonts.outfit(fontWeight: FontWeight.bold))),
        content: Text(
          'Voulez-vous refuser l\'invitation de ${widget.clinicName} ?',
          style: GoogleFonts.outfit(),
        ),
        actions: [
          TextButton3D(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey)),
          ),
          TextButton3D(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Refuser', style: GoogleFonts.outfit(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() => _loading = true);
    try {
      await FirebaseFirestore.instance
          .collection('establishment_invitations')
          .doc(widget.invitationId)
          .update({'status': 'rejected', 'rejected_at': FieldValue.serverTimestamp()});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Invitation refusée.'),
        ));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF007560), Color(0xFF14B8A6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF007560).withValues(alpha: 0.22),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icône établissement
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.business_rounded, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),

          // Texte invitation
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Invitation reçue',
                  style: GoogleFonts.outfit(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.clinicName,
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${widget.serviceName} · ${widget.roleLabel}',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 10),

                // Boutons Accepter / Refuser
                _loading
                    ? const SizedBox(
                        height: 28,
                        width: 28,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                      )
                    : Row(
                        children: [
                          // Accepter
                          Expanded(
                            child: ElevatedButton3D(
                              onPressed: _accept,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF007560),
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                elevation: 0,
                              ),
                              child: Text(
                                'Accepter',
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Refuser
                          OutlinedButton3D(
                            onPressed: _reject,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white54),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: Text(
                              'Refuser',
                              style: GoogleFonts.outfit(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
