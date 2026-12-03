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

  @override
  Widget build(BuildContext context) {
    final uid = currentUserUid;
    if (uid.isEmpty) return const SizedBox.shrink();

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (context, userSnap) {
        final uData = userSnap.data?.data() ?? {};
        final userPhone = ((uData['phone_number'] ?? uData['phone']) as String?)?.trim() ?? '';

        // Invitations ouvertes : rattachées par la clé téléphone de la fiche (8 derniers chiffres).
        final myKey = EstablishmentService.phoneKey(userPhone);
        if (userSnap.hasData && myKey.isNotEmpty && uData['phone_key'] != myKey) {
          FirebaseFirestore.instance.collection('users').doc(uid)
              .set({'phone_key': myKey}, SetOptions(merge: true))
              .catchError((_) {});
        }
        final inv = FirebaseFirestore.instance.collection('establishment_invitations');
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: inv.where('status', isEqualTo: 'pending').where('user_uid', isEqualTo: uid).snapshots(),
          builder: (context, mineSnap) {
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: myKey.isEmpty || uData['phone_key'] != myKey
                  ? const Stream.empty()
                  : inv
                      .where('status', isEqualTo: 'pending')
                      .where('user_uid', isEqualTo: '')
                      .where('phone_key', isEqualTo: myKey)
                      .snapshots(),
              builder: (context, openSnap) {
                final matched = [...?mineSnap.data?.docs, ...?openSnap.data?.docs];
                return _buildList(context, matched, uid);
              },
            );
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
