import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service central du mode hors-ligne pour Allo Docteur.
///
/// Fonctionnalités :
/// - Détection temps réel de la connectivité (via connectivity_plus)
/// - Activation du cache Firestore offline (persistance automatique)
/// - Mise en cache locale des données patient critiques (SharedPreferences)
/// - Synchronisation automatique à la reconnexion
class OfflineService extends ChangeNotifier {
  // ─── Singleton ───────────────────────────────────────────────────────────
  static final OfflineService _instance = OfflineService._internal();
  factory OfflineService() => _instance;
  OfflineService._internal();

  // ─── État ────────────────────────────────────────────────────────────────
  bool _isOnline = true;
  bool get isOnline => _isOnline;
  bool get isOffline => !_isOnline;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  SharedPreferences? _prefs;

  // ─── Clés SharedPreferences ──────────────────────────────────────────────
  static const String _keyPatientId = 'offline_patient_id';
  static const String _keyPatientName = 'offline_patient_name';
  static const String _keyPatientEmail = 'offline_patient_email';
  static const String _keyPrescriptions = 'offline_prescriptions';
  static const String _keyAppointments = 'offline_appointments';
  static const String _keyLastSync = 'offline_last_sync';

  // ─── Initialisation ──────────────────────────────────────────────────────

  /// Initialise le service — à appeler une fois au démarrage de l'app.
  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();

    // Activer la persistance Firestore offline (non-web uniquement)
    if (!kIsWeb) {
      try {
        FirebaseFirestore.instance.settings = const Settings(
          persistenceEnabled: true,
          cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
        );
      } catch (_) {
        // Déjà initialisé
      }
    }
    // Sur Web, Firestore gère son propre cache via les settings standards, inutile d'appeler enablePersistence qui déclenche failed-precondition lors des hot restarts.

    // Écouter les changements de connectivité
    _connectivitySub = Connectivity()
        .onConnectivityChanged
        .listen(_onConnectivityChanged);

    // Vérifier l'état initial
    final result = await Connectivity().checkConnectivity();
    _updateOnlineStatus(result);
  }

  void _onConnectivityChanged(List<ConnectivityResult> results) {
    _updateOnlineStatus(results);
  }

  void _updateOnlineStatus(List<ConnectivityResult> results) {
    final wasOnline = _isOnline;
    _isOnline = results.any((r) => r != ConnectivityResult.none);

    if (_isOnline != wasOnline) {
      notifyListeners();
      if (_isOnline) {
        // Vient de se reconnecter — synchroniser
        _syncOnReconnect();
      }
    }
  }

  // ─── Mise en cache des données patient ───────────────────────────────────

  /// Met en cache le profil patient (appelé à la connexion).
  Future<void> cachePatientProfile({
    required String patientId,
    required String name,
    required String email,
  }) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setString(_keyPatientId, patientId);
    await prefs.setString(_keyPatientName, name);
    await prefs.setString(_keyPatientEmail, email);
    await prefs.setString(_keyLastSync, DateTime.now().toIso8601String());
  }

  /// Met en cache la liste des ordonnances.
  Future<void> cachePrescriptions(
      List<Map<String, dynamic>> prescriptions) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setString(_keyPrescriptions, jsonEncode(prescriptions));
    await prefs.setString(_keyLastSync, DateTime.now().toIso8601String());
  }

  /// Met en cache la liste des rendez-vous.
  Future<void> cacheAppointments(
      List<Map<String, dynamic>> appointments) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setString(_keyAppointments, jsonEncode(appointments));
    await prefs.setString(_keyLastSync, DateTime.now().toIso8601String());
  }

  // ─── Lecture du cache ────────────────────────────────────────────────────

  String get cachedPatientId => _prefs?.getString(_keyPatientId) ?? '';
  String get cachedPatientName =>
      _prefs?.getString(_keyPatientName) ?? 'Patient';
  String get cachedPatientEmail => _prefs?.getString(_keyPatientEmail) ?? '';

  List<Map<String, dynamic>> get cachedPrescriptions {
    final raw = _prefs?.getString(_keyPrescriptions);
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded.cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  List<Map<String, dynamic>> get cachedAppointments {
    final raw = _prefs?.getString(_keyAppointments);
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded.cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  String get lastSyncLabel {
    final raw = _prefs?.getString(_keyLastSync);
    if (raw == null) return 'Jamais synchronisé';
    try {
      final dt = DateTime.parse(raw).toLocal();
      final now = DateTime.now();
      final diff = now.difference(dt);
      if (diff.inMinutes < 1) return 'A l\'instant';
      if (diff.inMinutes < 60) return 'Il y a \${diff.inMinutes} min';
      if (diff.inHours < 24) return 'Il y a \${diff.inHours}h';
      return 'Il y a \${diff.inDays} jour(s)';
    } catch (_) {
      return 'Inconnu';
    }
  }

  // ─── Item 9 : File hors-ligne pour relèves, alertes et invitations ──────────

  // Clés des queues hors-ligne
  static const String _keyOfflineReleves = 'offline_queue_releves';
  static const String _keyOfflineAlerts = 'offline_queue_alerts';
  static const String _keyOfflineInvitations = 'offline_queue_invitations';

  /// Ajoute une relève à la file hors-ligne locale.
  Future<void> queueShiftHandover(Map<String, dynamic> handoverData) async {
    await _pushToQueue(_keyOfflineReleves, handoverData);
  }

  /// Ajoute une alerte d'escalade à la file hors-ligne locale.
  Future<void> queueAlertEscalation(Map<String, dynamic> alertData) async {
    await _pushToQueue(_keyOfflineAlerts, alertData);
  }

  /// Ajoute une invitation de service à la file hors-ligne locale.
  Future<void> queueServiceInvitation(Map<String, dynamic> invData) async {
    await _pushToQueue(_keyOfflineInvitations, invData);
  }

  Future<void> _pushToQueue(String key, Map<String, dynamic> item) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final raw = prefs.getString(key) ?? '[]';
    List<dynamic> queue;
    try {
      queue = jsonDecode(raw) as List<dynamic>;
    } catch (_) {
      queue = [];
    }
    item['_queued_at'] = DateTime.now().toIso8601String();
    queue.add(item);
    await prefs.setString(key, jsonEncode(queue));
    debugPrint('[OfflineService] Item ajouté à la file $key (${queue.length} en attente)');
  }

  /// Vide et retourne tous les éléments d'une file.
  Future<List<Map<String, dynamic>>> flushQueue(String key) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final raw = prefs.getString(key) ?? '[]';
    List<dynamic> queue;
    try {
      queue = jsonDecode(raw) as List<dynamic>;
    } catch (_) {
      queue = [];
    }
    await prefs.setString(key, '[]');
    return queue.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  /// Nombre d'éléments en file hors-ligne (toutes queues confondues).
  Future<int> pendingQueueCount() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    int total = 0;
    for (final key in [_keyOfflineReleves, _keyOfflineAlerts, _keyOfflineInvitations]) {
      final raw = prefs.getString(key) ?? '[]';
      try {
        total += (jsonDecode(raw) as List).length;
      } catch (_) {}
    }
    return total;
  }

  // ─── Item 9 : SMS d'alerte sans données médicales ────────────────────────────

  /// Enregistre une alerte SMS à envoyer (sans aucune donnée médicale).
  /// Le message ne contient que "Allô Docteur: Une alerte vous attend."
  /// La logique d'envoi SMS réel doit être connectée à un backend dédié.
  Future<void> sendMedicalAlertSms({
    required String recipientPhone,
    String? recipientName,
  }) async {
    // Message conforme au cahier de charge : AUCUNE donnée médicale
    const smsBody = 'Allô Docteur: Une alerte vous attend. Connectez-vous à l\'application.';

    if (_isOnline) {
      await _dispatchSms(recipientPhone, smsBody);
    } else {
      // Mettre en file hors-ligne pour envoi dès reconnexion
      await _pushToQueue('offline_queue_sms', {
        'recipient_phone': recipientPhone,
        'message': smsBody,
        'queued_at': DateTime.now().toIso8601String(),
      });
      debugPrint('[OfflineService] SMS mis en file hors-ligne pour $recipientPhone');
    }
  }

  Future<void> _dispatchSms(String phone, String message) async {
    // Point d'extension : appeler votre backend SMS (Twilio, Vonage, etc.)
    // Exemple : POST https://your-backend/api/sms { phone, message }
    debugPrint('[OfflineService] SMS envoyé à $phone : $message');
    // TODO: Implémenter l'appel HTTP réel vers le service SMS
  }

  // Synchronisation des SMS en attente à la reconnexion
  Future<void> _flushSmsQueue() async {
    final queue = await flushQueue('offline_queue_sms');
    for (final item in queue) {
      try {
        await _dispatchSms(
          (item['recipient_phone'] as String?) ?? '',
          (item['message'] as String?) ?? '',
        );
      } catch (e) {
        debugPrint('[OfflineService] Erreur envoi SMS différé : $e');
      }
    }
  }

  /// Vide les files Firestore (relèves, alertes, invitations) accumulées hors-ligne.
  Future<void> _flushOfflineQueues() async {
    final firestore = FirebaseFirestore.instance;

    // 1. Relèves
    final releves = await flushQueue(_keyOfflineReleves);
    for (final item in releves) {
      try {
        item.remove('_queued_at');
        await firestore.collection('shift_handovers').add(item);
      } catch (e) {
        debugPrint('[OfflineService] Erreur flush relève : $e');
      }
    }

    // 2. Alertes
    final alertes = await flushQueue(_keyOfflineAlerts);
    for (final item in alertes) {
      try {
        item.remove('_queued_at');
        await firestore.collection('alert_escalations').add(item);
      } catch (e) {
        debugPrint('[OfflineService] Erreur flush alerte : $e');
      }
    }

    // 3. Invitations
    final invitations = await flushQueue(_keyOfflineInvitations);
    for (final item in invitations) {
      try {
        item.remove('_queued_at');
        await firestore.collection('service_invitations').add(item);
      } catch (e) {
        debugPrint('[OfflineService] Erreur flush invitation : $e');
      }
    }

    final total = releves.length + alertes.length + invitations.length;
    if (total > 0) {
      debugPrint('[OfflineService] $total éléments hors-ligne synchronisés vers Firestore.');
    }
  }

  // ─── Synchronisation à la reconnexion ────────────────────────────────────

  Future<void> _syncOnReconnect() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;

      // Re-télécharger les ordonnances
      final prescSnap = await FirebaseFirestore.instance
          .collection('prescriptions')
          .where('patientId', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();

      final prescriptions = prescSnap.docs.map((d) {
        final data = d.data();
        data['id'] = d.id;
        return data;
      }).toList();
      await cachePrescriptions(prescriptions);

      // Re-télécharger les RDV
      final apptSnap = await FirebaseFirestore.instance
          .collection('appointments')
          .where('patientId', isEqualTo: uid)
          .orderBy('date', descending: true)
          .limit(30)
          .get();

      final appointments = apptSnap.docs.map((d) {
        final data = d.data();
        data['id'] = d.id;
        return data;
      }).toList();
      await cacheAppointments(appointments);

      // Item 9 : Vider les files hors-ligne (relèves, alertes, invitations, SMS)
      await _flushOfflineQueues();
      await _flushSmsQueue();

      debugPrint(
          '[OfflineService] Synchronisation terminée après reconnexion');
    } catch (e) {
      debugPrint('[OfflineService] Erreur de synchronisation : \$e');
    }
  }

  /// Forcer une synchronisation manuelle.
  Future<void> forceSyncNow() async {
    if (!_isOnline) return;
    await _syncOnReconnect();
    notifyListeners();
  }

  // ─── Nettoyage ───────────────────────────────────────────────────────────

  @override
  void dispose() {
    _connectivitySub?.cancel();
    super.dispose();
  }
}
