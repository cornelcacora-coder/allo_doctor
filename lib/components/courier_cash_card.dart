import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '/auth/firebase_auth/auth_util.dart';
import '/flutter_flow/anim3d.dart';
import '/flutter_flow/buttons3d.dart';

/// Espèces encaissées par les livreurs et pas encore remises à la pharmacie.
class CourierCashCard extends StatelessWidget {
  const CourierCashCard({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('courier_cash')
          .where('pharmacy_id', isEqualTo: currentUserUid)
          .where('status', isEqualTo: 'due')
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) return const SizedBox.shrink();
        final byCourier = <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};
        for (final d in docs) {
          byCourier.putIfAbsent((d.data()['livreur_name'] ?? 'Livreur').toString(), () => []).add(d);
        }
        num total(List<QueryDocumentSnapshot<Map<String, dynamic>>> l) =>
            l.fold<num>(0, (s, d) => s + (num.tryParse('${d.data()['amount'] ?? 0}') ?? 0));
        return Card3D(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFFD8B0)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.payments_outlined, color: Color(0xFFE67E22)),
                const SizedBox(width: 8),
                Expanded(child: Text3D(child: Text('Espèces chez les livreurs',
                    style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700, color: const Color(0xFF0D2B1F))))),
                Text('${total(docs)} FCFA',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.w800, color: const Color(0xFFE67E22))),
              ]),
              const SizedBox(height: 10),
              ...byCourier.entries.map((e) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(children: [
                      Expanded(child: Text('${e.key} — ${e.value.length} livraison(s)',
                          style: GoogleFonts.outfit(fontSize: 13, color: const Color(0xFF56605B)))),
                      Text('${total(e.value)} FCFA', style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w700)),
                      const SizedBox(width: 8),
                      TextButton3D(
                        onPressed: () async {
                          final batch = FirebaseFirestore.instance.batch();
                          for (final d in e.value) {
                            batch.update(d.reference, {
                              'status': 'settled',
                              'settled_at': FieldValue.serverTimestamp(),
                            });
                          }
                          await batch.commit();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text('Espèces de ${e.key} reçues ✓'),
                              backgroundColor: const Color(0xFF007560),
                            ));
                          }
                        },
                        child: const Text('Reçu'),
                      ),
                    ]),
                  )),
            ]),
          ),
        );
      },
    );
  }
}
