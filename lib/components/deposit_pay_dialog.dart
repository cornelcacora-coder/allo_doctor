import 'package:flutter/material.dart';

/// Paiement de l'acompte en MODE TEST : demande le numéro MTN (jamais le code secret).
/// Renvoie le numéro (9 chiffres), ou null si le patient annule. Aucun argent n'est débité.
Future<String?> askDepositPhone(BuildContext context, Object deposit) async {
  final phoneCtrl = TextEditingController();
  String? phoneError;
  final phone = await showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialog) => AlertDialog(
        title: const Text('Payer l\'acompte — MODE TEST'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Acompte à payer : $deposit FCFA\n\n'
              "Aucun argent n'est débité. Ne saisissez jamais votre code secret MoMo ici."),
          const SizedBox(height: 14),
          TextField(
            controller: phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: 'Votre numéro MTN',
              hintText: '06 123 45 67',
              errorText: phoneError,
              errorMaxLines: 2,
              border: const OutlineInputBorder(),
            ),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(
            onPressed: () {
              final digits = phoneCtrl.text.replaceAll(RegExp(r'[^0-9]'), '').replaceFirst(RegExp(r'^(00)?242'), '');
              if (!RegExp(r'^06\d{7}$').hasMatch(digits)) {
                setDialog(() => phoneError = 'Numéro MTN invalide (9 chiffres, commence par 06)');
                return;
              }
              Navigator.pop(ctx, digits);
            },
            child: const Text('Payer (test)'),
          ),
        ],
      ),
    ),
  );
  Future.delayed(const Duration(seconds: 1), phoneCtrl.dispose); // après la fermeture
  return phone;
}
