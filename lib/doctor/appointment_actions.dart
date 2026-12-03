import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/backend/notification_service.dart';
import '/backend/slot_counter_service.dart';
import '/flutter_flow/anim3d.dart';
import '/flutter_flow/app_i18n.dart';
import '/flutter_flow/buttons3d.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// Actions du médecin sur un rendez-vous, communes à l'agenda et à « Mes Visites ».

Future<void> acceptAppointment(BuildContext context, AppointmentsRecord appt) async {
  await appt.reference.update({'status': 'confirmed', 'updated_at': FieldValue.serverTimestamp()});
  if (appt.patientId.isNotEmpty) {
    await NotificationService.sendNotification(
      recipientUid: appt.patientId,
      title: '✅ Rendez-vous confirmé',
      message: 'Le Dr. ${currentUserDisplayName.isNotEmpty ? currentUserDisplayName : "votre médecin"} a confirmé votre rendez-vous.',
      type: 'appointment',
      referenceId: appt.reference.id,
    );
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Rendez-vous validé ✓'), backgroundColor: Color(0xFF00A884), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
    );
  }
}

Future<void> refuseAppointment(BuildContext context, AppointmentsRecord appt) async {
  final confirm = await showDialog3D<bool>(
    context: context,
    builder: (dCtx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      title: Text3D(child: Text('Refuser le rendez-vous ?', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16))),
      content: Text('Le patient sera averti que sa demande a été refusée.'),
      actions: [
        TextButton3D(onPressed: () => Navigator.pop(dCtx, false), child: Text(AppI18n.instance.t('cancel'), style: TextStyle(color: Colors.grey.shade600))),
        ElevatedButton3D(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
          onPressed: () => Navigator.pop(dCtx, true),
          child: Text(AppI18n.instance.t('doc_refuse')),
        ),
      ],
    ),
  );
  if (confirm == true) {
    await appt.reference.update({
      'status': 'refused',
      if (appt.snapshotData['payment_status'] == 'deposit_paid_30') 'refund_status': 'to_refund',
      'updated_at': FieldValue.serverTimestamp(),
    });
    await SlotCounterService.release(appt.snapshotData);
    if (appt.patientId.isNotEmpty) {
      await NotificationService.sendNotification(
        recipientUid: appt.patientId,
        title: '❌ Rendez-vous refusé',
        message: 'Le Dr. ${currentUserDisplayName.isNotEmpty ? currentUserDisplayName : "votre médecin"} ne peut pas accepter ce rendez-vous.',
        type: 'appointment',
        referenceId: appt.reference.id,
      );
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Rendez-vous refusé.'), backgroundColor: Colors.red, behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
      );
    }
  }
}

/// Fin de consultation : enregistre le montant réellement encaissé (base des revenus).
Future<void> completeAppointment(BuildContext context, AppointmentsRecord appt) async {
  final d = appt.snapshotData;
  // Rendez-vous d'établissement : l'encaissement est saisi par la caisse, pas par le médecin.
  if ((d['clinic_id'] ?? d['clinic_uid'] ?? '').toString().isNotEmpty) {
    await appt.reference.update({
      'status': 'completed',
      'completed_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    });
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Consultation terminée. L\'encaissement sera saisi par la caisse de l\'établissement.'),
        backgroundColor: Color(0xFF00A884),
      ));
    }
    return;
  }
  final due =(d['remaining_amount'] ?? d['total_price'] ?? '').toString().replaceAll(RegExp(r'[^0-9]'), '');
  final amountCtrl = TextEditingController(text: due);
  final amount = await showDialog3D<int>(
    context: context,
    builder: (dCtx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text3D(child: Text('Consultation terminée', style: GoogleFonts.outfit(fontWeight: FontWeight.bold))),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('Montant réellement encaissé pour ${appt.patientName.isNotEmpty ? appt.patientName : "ce patient"} :',
            style: GoogleFonts.outfit(fontSize: 13)),
        const SizedBox(height: 10),
        Field3D(child: TextField(
          controller: amountCtrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            suffixText: 'FCFA',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        )),
      ]),
      actions: [
        TextButton3D(onPressed: () => Navigator.pop(dCtx), child: const Text('Annuler')),
        ElevatedButton3D(
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF007560), foregroundColor: Colors.white),
          onPressed: () => Navigator.pop(dCtx, int.tryParse(amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0),
          child: const Text('Valider'),
        ),
      ],
    ),
  );
  Future.delayed(const Duration(seconds: 1), amountCtrl.dispose); // après la fermeture
  if (amount == null) return;
  await appt.reference.update({
    'status': 'completed',
    'amount_paid': amount,
    'payment_status': amount > 0 ? 'paid' : (d['payment_status'] ?? 'to_pay_on_site'),
    'paid_at': FieldValue.serverTimestamp(),
    'completed_at': FieldValue.serverTimestamp(),
    'updated_at': FieldValue.serverTimestamp(),
  });
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Consultation terminée — $amount FCFA encaissés ✓'),
      backgroundColor: const Color(0xFF007560),
    ));
  }
}
