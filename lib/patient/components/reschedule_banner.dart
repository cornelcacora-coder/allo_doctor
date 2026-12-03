import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '/auth/firebase_auth/auth_util.dart';
import '/backend/notification_service.dart';
import '/backend/slot_counter_service.dart';

/// Réponse du patient à un report proposé par le médecin.
Future<void> answerReschedule(
    BuildContext context, DocumentReference ref, Map<String, dynamic> data, bool accept) async {
  try {
    await ref.update({
      'status': accept ? 'confirmed' : 'cancelled',
      if (!accept) 'cancelled_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    });
    if (!accept) await SlotCounterService.release(data);
    final doctorId = (data['doctor_id'] ?? data['doctor_uid'] ?? '').toString();
    if (doctorId.isNotEmpty) {
      await NotificationService.sendNotification(
        recipientUid: doctorId,
        title: accept ? '✅ Report accepté' : '📅 Report refusé',
        message: accept
            ? 'Le patient a accepté le nouveau créneau proposé.'
            : 'Le patient a refusé le nouveau créneau proposé.',
        type: 'appointment',
        referenceId: ref.id,
      );
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(accept ? 'Nouveau créneau accepté ✓' : 'Rendez-vous annulé.'),
        backgroundColor: accept ? const Color(0xFF00A884) : Colors.grey.shade800,
      ));
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Réponse impossible : $e'), backgroundColor: Colors.red));
    }
  }
}

/// Accueil patient : chaque report en attente de réponse, avec « Accepter » et « Refuser ».
class RescheduleBanner extends StatefulWidget {
  const RescheduleBanner({super.key});

  @override
  State<RescheduleBanner> createState() => _RescheduleBannerState();
}

class _RescheduleBannerState extends State<RescheduleBanner> {
  String _uid = '';
  Stream<QuerySnapshot<Map<String, dynamic>>>? _stream;

  @override
  Widget build(BuildContext context) {
    final uid = currentUserUid;
    if (uid.isEmpty) return const SizedBox.shrink();
    if (uid != _uid) {
      _uid = uid;
      _stream = FirebaseFirestore.instance
          .collection('appointments')
          .where(Filter.or(Filter('patient_id', isEqualTo: uid), Filter('patient_uid', isEqualTo: uid)))
          .snapshots();
    }
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _stream,
      builder: (context, snapshot) {
        final docs = (snapshot.data?.docs ?? []).where((d) => d.data()['status'] == 'rescheduled');
        return Column(children: [for (final doc in docs) _card(context, doc.reference, doc.data())]);
      },
    );
  }

  Widget _card(BuildContext context, DocumentReference ref, Map<String, dynamic> data) {
    final doctor = (data['doctor_name'] ?? '').toString();
    final clinic = (data['clinic_name'] ?? '').toString();
    final day = (data['rescheduled_day'] ?? data['day'] ?? '').toString();
    final slot = (data['rescheduled_slot'] ?? data['time_slot'] ?? '').toString();
    final note = (data['rescheduled_note'] ?? '').toString();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3CD),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE67E22)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          '📅 ${doctor.isNotEmpty ? "Dr. $doctor" : clinic.isNotEmpty ? clinic : "Votre médecin"} propose un nouveau créneau',
          style: GoogleFonts.outfit(fontSize: 13.5, fontWeight: FontWeight.bold, color: const Color(0xFF7A4A00)),
        ),
        const SizedBox(height: 4),
        Text('$day à $slot',
            style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
        if (note.isNotEmpty)
          Text('Motif : $note', style: GoogleFonts.outfit(fontSize: 12, color: Colors.black87)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(foregroundColor: Colors.red, backgroundColor: Colors.white),
              onPressed: () => answerReschedule(context, ref, data, false),
              child: const Text('Refuser'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF007560)),
              onPressed: () => answerReschedule(context, ref, data, true),
              child: const Text('Accepter'),
            ),
          ),
        ]),
      ]),
    );
  }
}
