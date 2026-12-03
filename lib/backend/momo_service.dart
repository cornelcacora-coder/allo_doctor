import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

/// Serveur de paiement (fonction Vercel). Sur Firebase Hosting, passer l'adresse complète :
/// flutter build web --dart-define=MOMO_URL=https://<projet>.vercel.app/api/momo
const String _momoUrl = String.fromEnvironment('MOMO_URL', defaultValue: '/api/momo');

/// Paiement simulé dans l'application, sans MTN ni serveur. Pour passer à l'API MTN :
/// --dart-define=MOMO_SIMULATION=false, et momoSimulationAllowed() = false dans les règles.
const bool momoSimulation = bool.fromEnvironment('MOMO_SIMULATION', defaultValue: true);

const _unavailable = "Le paiement MoMo dans l'application n'est pas encore activé.";

/// `action` : 'pay' (envoie la demande au téléphone) ou 'status'.
/// Renvoie 'pending', 'successful', 'failed' ou 'none' ; lève un message lisible sinon.
Future<String> momoCall(String action, String orderId, {String? phone}) async {
  final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
  if (idToken == null) throw 'Vous devez être connecté.';
  final http.Response res;
  try {
    res = await http
        .post(
          Uri.base.resolve(_momoUrl),
          headers: {'Authorization': 'Bearer $idToken', 'Content-Type': 'application/json'},
          body: jsonEncode({'action': action, 'orderId': orderId, if (phone != null) 'phone': phone}),
        )
        .timeout(const Duration(seconds: 30));
  } catch (_) {
    throw 'Serveur de paiement injoignable. Vérifiez votre connexion.';
  }
  Map<String, dynamic> body;
  try {
    body = jsonDecode(res.body) as Map<String, dynamic>;
  } catch (_) {
    throw _unavailable; // adresse sans fonction de paiement
  }
  if (res.statusCode == 200) return (body['status'] ?? 'pending').toString();
  throw switch (body['error']) {
    'not_configured' => _unavailable,
    'phone' => 'Numéro MTN invalide (ex. : 06 123 45 67).',
    'already_paid' => 'Cette commande est déjà payée.',
    'in_progress' => 'Une demande de paiement est déjà en cours.',
    'not_confirmed' => "La pharmacie n'a pas encore confirmé la commande.",
    'not_momo' => "Cette commande n'a pas été passée en Mobile Money.",
    'amount' => 'Le montant de la commande est invalide.',
    'mtn_refused' || 'mtn_auth' || 'mtn_unreachable' || 'mtn_status' => 'MTN ne répond pas. Réessayez dans un instant.',
    _ => 'Paiement impossible pour le moment.',
  };
}
