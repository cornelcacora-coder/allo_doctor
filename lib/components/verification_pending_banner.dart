import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '/auth/firebase_auth/auth_util.dart';

/// Bandeau affiché tant que le compte médecin / établissement n'est pas vérifié.
class VerificationPendingBanner extends StatelessWidget {
  const VerificationPendingBanner({super.key});

  @override
  Widget build(BuildContext context) {
    if (currentUserUid.isEmpty) return const SizedBox.shrink();
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').doc(currentUserUid).snapshots(),
      builder: (context, snap) {
        final s = (snap.data?.data()?['verification_status'] ?? '').toString();
        if (s != 'pending' && s != 'rejected') return const SizedBox.shrink();
        final rejected = s == 'rejected';
        return Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: rejected ? const Color(0xFFFDECEC) : const Color(0xFFFFF4E5),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: rejected ? Colors.red.shade200 : const Color(0xFFFFD8B0)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(rejected ? Icons.block_rounded : Icons.hourglass_top_rounded,
                color: rejected ? Colors.red.shade700 : const Color(0xFFE67E22)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                rejected
                    ? 'Votre compte n\'a pas été validé. Contactez le support Allô Docteur avec votre numéro d\'Ordre.'
                    : 'Compte en attente de vérification par l\'administrateur. Vous pouvez compléter votre profil ; '
                        'les fonctions professionnelles (dossiers patients, admissions, personnel, facturation, '
                        'commandes, courses) s\'ouvriront après validation.',
                style: GoogleFonts.outfit(fontSize: 12.5, color: const Color(0xFF0D2B1F)),
              ),
            ),
          ]),
        );
      },
    );
  }
}
