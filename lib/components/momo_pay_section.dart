import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '/backend/momo_service.dart';
import '/backend/notification_service.dart';

/// Paiement MoMo d'une commande confirmée, côté patient.
class MomoPaySection extends StatefulWidget {
  const MomoPaySection({super.key, required this.orderId, required this.order});

  final String orderId;
  final Map<String, dynamic> order;

  @override
  State<MomoPaySection> createState() => _MomoPaySectionState();
}

class _MomoPaySectionState extends State<MomoPaySection> {
  bool _busy = false;

  void _say(String message, [Color? color]) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  Future<String?> _askPhone() {
    final controller = TextEditingController(text: (widget.order['momo_number'] ?? '').toString());
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Payer avec MTN MoMo'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'Numéro MTN (ex. : 06 123 45 67)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('Envoyer')),
        ],
      ),
    );
  }

  /// Suit la demande jusqu'à la réponse du patient sur son téléphone (environ une minute et demie).
  Future<void> _follow(String status) async {
    var current = status;
    for (var i = 0; current == 'pending' && i < 22 && mounted; i++) {
      await Future.delayed(const Duration(seconds: 4));
      current = await momoCall('status', widget.orderId);
    }
    if (current == 'successful') {
      _say('Paiement reçu.', const Color(0xFF00A884));
    } else if (current == 'failed') {
      _say("Paiement refusé ou annulé. Aucun montant n'a été validé.", Colors.red);
    } else {
      _say('Paiement toujours en attente. Appuyez sur « Vérifier le paiement » plus tard.');
    }
  }

  Future<void> _run(Future<String> Function() start) async {
    setState(() => _busy = true);
    try {
      final status = await start();
      if (status == 'pending') _say('Validez le paiement avec votre code secret sur votre téléphone.');
      await _follow(status);
    } catch (e) {
      _say('$e', Colors.red);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Démonstration : aucun argent débité, la commande est seulement marquée « test ».
  Future<void> _simulate() async {
    final o = widget.order;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('MoMo — MODE TEST'),
        content: Text('Simuler le paiement de ${o['total_price']} FCFA ?\n\n'
            "Aucun argent n'est débité. Ne saisissez jamais votre code secret MoMo ici."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simuler le paiement')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await FirebaseFirestore.instance.collection('orders').doc(widget.orderId).update({
        'momo_simulated': true,
        'updated_at': FieldValue.serverTimestamp(),
      });
      _say('Paiement TEST enregistré (argent fictif).', const Color(0xFF00A884));
    } catch (e) {
      _say('Paiement test impossible : $e', Colors.red);
      if (mounted) setState(() => _busy = false);
      return;
    }
    try {
      await NotificationService.sendNotification(
        recipientUid: (o['pharmacy_id'] ?? '').toString(),
        title: 'Paiement MoMo de TEST',
        message: 'Paiement simulé de ${o['total_price']} F pour ${o['medicine_name'] ?? 'une commande'} (argent fictif).',
        type: 'pharmacy_order',
        referenceId: widget.orderId,
      );
    } catch (_) {}
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    if (o['payment_mode'] != 'momo') return const SizedBox.shrink();

    if (o['momo_paid'] == true || o['momo_simulated'] == true) {
      final test = o['momo_test'] == true || o['momo_paid'] != true;
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text(
          test ? 'Payé par MoMo — TEST (argent fictif)' : 'Payé par MoMo : ${o['momo_amount']} FCFA',
          style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold, color: test ? Colors.orange.shade800 : const Color(0xFF00A884)),
        ),
      );
    }
    if (o['status'] != 'confirmed') return const SizedBox.shrink();

    final pending = o['momo_status'] == 'pending';
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFCC00), foregroundColor: Colors.black87),
          icon: _busy
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.phone_android, size: 16),
          label: Text(
            _busy
                ? 'Paiement en cours…'
                : momoSimulation
                    ? 'Payer ${o['total_price']} FCFA avec MoMo (TEST)'
                    : (pending ? 'Vérifier le paiement' : 'Payer ${o['total_price']} FCFA avec MTN MoMo'),
            style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
          ),
          onPressed: _busy
              ? null
              : () async {
                  if (momoSimulation) {
                    await _simulate();
                    return;
                  }
                  if (pending) {
                    await _run(() => momoCall('status', widget.orderId));
                    return;
                  }
                  final phone = await _askPhone();
                  if (phone == null || phone.isEmpty || !mounted) return;
                  await _run(() => momoCall('pay', widget.orderId, phone: phone));
                },
        ),
      ),
    );
  }
}
