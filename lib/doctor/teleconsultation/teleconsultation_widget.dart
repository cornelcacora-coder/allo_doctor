import '/auth/role_guard.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/app_i18n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:permission_handler/permission_handler.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'teleconsultation_model.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
export 'teleconsultation_model.dart';

// ─────────────────────────────────────────────────────────────────────────────
// ⚠️  Remplacez ces valeurs par vos vraies clés Agora
// ─────────────────────────────────────────────────────────────────────────────
const String _agoraAppId = '9e739b91c1a74213a364c259f66fb305';
// Une salle privée par rendez-vous : « appt_<id> ». Plus de salle ni de jeton partagés.
String _channelFor(String appointmentId) => 'appt_$appointmentId';

/// Serveur de jetons (fonction Vercel), adresse complète pour marcher aussi depuis Firebase Hosting.
/// Autre serveur : flutter build web --dart-define=AGORA_TOKEN_URL=https://...
const String _tokenUrl = String.fromEnvironment('AGORA_TOKEN_URL',
    defaultValue: 'https://allodoctor.vercel.app/api/agora-token');

/// Jeton de la salle, délivré par le serveur après vérification (participant, rendez-vous du jour).
/// Renvoie '' si le serveur n'est pas encore configuré ; lève une erreur lisible s'il refuse.
Future<String> _fetchAgoraToken(String appointmentId) async {
  final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
  if (idToken == null) throw 'Vous devez être connecté.';
  final http.Response res;
  try {
    res = await http.post(Uri.base.resolve(_tokenUrl),
        headers: {'Authorization': 'Bearer $idToken', 'Content-Type': 'application/json'},
        body: jsonEncode({'appointmentId': appointmentId}));
  } catch (_) {
    return ''; // serveur injoignable : mode transitoire
  }
  if (res.statusCode == 200) {
    try {
      return (jsonDecode(res.body)['token'] ?? '').toString();
    } catch (_) {
      return ''; // adresse sans serveur de jetons (page web renvoyée)
    }
  }
  if (res.statusCode == 503 || res.statusCode == 404) return ''; // pas encore configuré
  final err = (() { try { return jsonDecode(res.body)['error']; } catch (_) { return ''; } })();
  switch (err) {
    case 'outside_window':
      throw "La salle n'est ouverte que le jour du rendez-vous, autour de l'heure prévue.";
    case 'not_confirmed':
      throw "Ce rendez-vous n'est pas confirmé.";
    default:
      throw "Vous n'êtes pas autorisé à rejoindre cette consultation.";
  }
}
// ─────────────────────────────────────────────────────────────────────────────

class TeleconsultationWidget extends StatefulWidget {
  const TeleconsultationWidget({
    super.key,
    this.channelName,
    this.token,
    this.patientName,
    this.appointmentId,
  });

  final String? channelName;
  final String? token;
  final String? patientName;
  final String? appointmentId;

  static String routeName = 'TeleConsultation';
  static String routePath = '/teleConsultation';

  @override
  State<TeleconsultationWidget> createState() => _TeleconsultationWidgetState();
}

class _TeleconsultationWidgetState extends State<TeleconsultationWidget> {
  late TeleconsultationModel _model;

  RtcEngine? _engine;
  bool _localUserJoined = false;
  bool _remoteUserJoined = false;
  int? _remoteUid;
  bool _muted = false;
  bool _cameraOff = false;
  bool _speakerOn = true;
  bool _isInitializing = true;
  String? _errorMessage;

  Duration _callDuration = Duration.zero;
  late final Stopwatch _stopwatch;

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if ((widget.appointmentId ?? '').isEmpty) await guardRole(context, 'medecin');
    });
    _model = createModel(context, () => TeleconsultationModel());
    _stopwatch = Stopwatch();
    // Après le premier affichage : la page doit exister avant de montrer un message.
    WidgetsBinding.instance.addPostFrameCallback((_) => _initAgora());
  }

  /// Message simple quand le navigateur ne donne pas la caméra ou le micro.
  String _deviceError(String error) {
    if (error.contains('NotAllowedError')) {
      return 'Caméra et micro non autorisés.\nCliquez sur le cadenas à gauche de l\'adresse, '
          'autorisez la caméra et le micro, puis rechargez la page.';
    }
    if (error.contains('NotFoundError')) return 'Aucune caméra ou aucun micro trouvé sur cet appareil.';
    if (error.contains('NotReadableError')) {
      return 'La caméra est déjà utilisée par une autre application ou un autre navigateur. Fermez-la puis réessayez.';
    }
    return 'La vidéo ne peut pas démarrer : $error';
  }

  void _showNoRoom(String msg) {
    if (!mounted) return;
    setState(() {
      _isInitializing = false;
      _errorMessage = msg;
    });
  }

  Future<void> _initAgora() async {
    try {
      // Seuls le patient et le médecin du rendez-vous (les règles le vérifient) entrent dans la salle.
      final apptId = widget.appointmentId ?? '';
      if (apptId.isEmpty) {
        _showNoRoom('Ouvrez la visioconsultation depuis un rendez-vous confirmé.');
        return;
      }
      try {
        final appt = await FirebaseFirestore.instance.collection('appointments').doc(apptId).get();
        final st = (appt.data()?['status'] ?? '').toString();
        if (!appt.exists || st != 'confirmed') {
          _showNoRoom('Ce rendez-vous n\x27est pas confirmé.');
          return;
        }
      } catch (_) {
        _showNoRoom('Vous n\x27êtes pas autorisé à rejoindre cette consultation.');
        return;
      }
      String token;
      try {
        token = await _fetchAgoraToken(apptId);
      } catch (e) {
        _showNoRoom(e.toString());
        return;
      }
      // Demande des permissions uniquement sur mobile (Android / iOS)
      // Sur le Web, le navigateur gère automatiquement la demande de permission
      if (!kIsWeb) {
        await [Permission.microphone, Permission.camera].request();
      }

      final engine = createAgoraRtcEngine();
      _engine = engine;

      await engine.initialize(const RtcEngineContext(
        appId: _agoraAppId,
        channelProfile: ChannelProfileType.channelProfileCommunication,
      ));

      engine.registerEventHandler(
        RtcEngineEventHandler(
          onJoinChannelSuccess: (connection, elapsed) {
            if (mounted) {
              setState(() {
                _localUserJoined = true;
                _isInitializing = false;
              });
              _stopwatch.start();
              _startTimer();
            }
          },
          onUserJoined: (connection, remoteUid, elapsed) {
            if (mounted) {
              setState(() {
                _remoteUid = remoteUid;
                _remoteUserJoined = true;
              });
            }
          },
          onUserOffline: (connection, remoteUid, reason) {
            if (mounted) {
              setState(() {
                _remoteUid = null;
                _remoteUserJoined = false;
              });
            }
          },
          onError: (err, msg) {
            if (mounted) {
              setState(() {
                _isInitializing = false;
                // Le compte Agora exige un jeton : sans serveur, l'entrée est refusée.
                _errorMessage = token.isEmpty
                    ? 'La vidéo n\'est pas encore activée : le serveur vidéo n\'est pas configuré.'
                    : 'La vidéo ne peut pas se connecter. Revenez en arrière puis réessayez. ($err)';
              });
            }
          },
        ),
      );

      await engine.enableVideo();
      await engine.enableAudio();
      await engine.startPreview();

      await engine.joinChannel(
        token: token,
        channelId: _channelFor(widget.appointmentId!),
        uid: 0,
        options: const ChannelMediaOptions(
          autoSubscribeAudio: true,
          autoSubscribeVideo: true,
          publishCameraTrack: true,
          publishMicrophoneTrack: true,
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _errorMessage = _deviceError(e.toString());
        });
      }
    }
  }

  void _startTimer() {
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted && _stopwatch.isRunning) {
        setState(() {
          _callDuration = _stopwatch.elapsed;
        });
        _startTimer();
      }
    });
  }

  Future<void> _toggleMute() async {
    setState(() => _muted = !_muted);
    try {
      await _engine?.muteLocalAudioStream(_muted);
    } catch (_) {}
  }

  Future<void> _toggleCamera() async {
    setState(() => _cameraOff = !_cameraOff);
    try {
      if (_cameraOff) {
        await _engine?.disableVideo();
      } else {
        await _engine?.enableVideo();
      }
    } catch (_) {}
  }

  Future<void> _switchCamera() async {
    try {
      await _engine?.switchCamera();
    } catch (_) {}
  }

  Future<void> _toggleSpeaker() async {
    setState(() => _speakerOn = !_speakerOn);
    try {
      await _engine?.setEnableSpeakerphone(_speakerOn);
    } catch (_) {}
  }

  Future<void> _endCall() async {
    _stopwatch.stop();
    try {
      await _engine?.leaveChannel();
      await _engine?.release();
    } catch (_) {}
    if (mounted) context.safePop();
  }

  @override
  void dispose() {
    AppI18n.instance.removeListener(_onLanguageChanged);
    _stopwatch.stop();
    _engine?.leaveChannel();
    _engine?.release();
    _model.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Fond : vidéo distante ──────────────────────────────────────────
          _buildRemoteView(),

          // ── Gradient overlay bas ──────────────────────────────────────────
          Positioned(
            left: 0, right: 0, bottom: 0,
            height: 260,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xDD0A0E1A)],
                ),
              ),
            ),
          ),

          // ── Gradient overlay haut ─────────────────────────────────────────
          Positioned(
            left: 0, right: 0, top: 0,
            height: 160,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xCC0A0E1A), Colors.transparent],
                ),
              ),
            ),
          ),

          // ── Header : nom patient + durée ──────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  // Bouton retour
                  GestureDetector(
                    onTap: _endCall,
                    child: Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.patientName ?? 'Patient',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Row(
                          children: [
                            Container(
                              width: 8, height: 8,
                              decoration: BoxDecoration(
                                color: _localUserJoined ? const Color(0xFF00A884) : Colors.orange,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _localUserJoined
                                  ? (_remoteUserJoined
                                      ? _formatDuration(_callDuration)
                                      : AppI18n.instance.t('doc_waiting_patient'))
                                  : AppI18n.instance.t('doc_connecting'),
                              style: GoogleFonts.outfit(
                                color: Colors.white70,
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Badge qualité réseau
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.wifi, color: Color(0xFF00A884), size: 14),
                        const SizedBox(width: 4),
                        Text(
                          'HD',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Vue locale (miniature) ────────────────────────────────────────
          Positioned(
            top: 120,
            right: 16,
            width: 110,
            height: 150,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                children: [
                  _buildLocalView(),
                  if (_cameraOff)
                    Container(
                      color: const Color(0xFF1A2035),
                      child: const Center(
                        child: Icon(Icons.videocam_off, color: Colors.white54, size: 32),
                      ),
                    ),
                  // Bordure
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white24, width: 1.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Message si pas encore connecté / erreur ────────────────────────
          if (_isInitializing || _errorMessage != null)
            Center(
              child: Container(
                padding: const EdgeInsets.all(24),
                margin: const EdgeInsets.symmetric(horizontal: 40),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A2035),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_errorMessage == null)
                      const CircularProgressIndicator(color: Color(0xFF00A884))
                    else
                      const Icon(Icons.error_outline, color: Colors.redAccent, size: 40),
                    const SizedBox(height: 16),
                    Text(
                      _errorMessage ?? AppI18n.instance.t('doc_init_call'),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(color: Colors.white70, fontSize: 14),
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 16),
                      TextButton3D(
                        onPressed: () => context.safePop(),
                        child: Text(
                          AppI18n.instance.t('doc_back'),
                          style: GoogleFonts.outfit(color: const Color(0xFF00A884)),
                        ),
                      ),
                    ]
                  ],
                ),
              ),
            ),

          // ── Contrôles en bas ─────────────────────────────────────────────
          Positioned(
            left: 0, right: 0, bottom: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Rangée 1 : contrôles secondaires
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _ControlChip(
                          icon: _speakerOn ? Icons.volume_up : Icons.volume_off,
                          label: _speakerOn ? AppI18n.instance.t('doc_speaker_on') : AppI18n.instance.t('doc_speaker_off'),
                          active: _speakerOn,
                          onTap: _toggleSpeaker,
                        ),
                        const SizedBox(width: 16),
                        _ControlChip(
                          icon: Icons.flip_camera_ios_outlined,
                          label: AppI18n.instance.t('doc_flip_camera'),
                          active: true,
                          onTap: _switchCamera,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Rangée 2 : contrôles principaux
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Micro
                        _RoundButton(
                          icon: _muted ? Icons.mic_off : Icons.mic,
                          backgroundColor: _muted
                              ? Colors.redAccent.withOpacity(0.3)
                              : Colors.white.withOpacity(0.15),
                          iconColor: _muted ? Colors.redAccent : Colors.white,
                          onTap: _toggleMute,
                          label: _muted ? AppI18n.instance.t('doc_muted') : AppI18n.instance.t('doc_mic'),
                        ),
                        // Raccrocher (central, grand)
                        GestureDetector(
                          onTap: _endCall,
                          child: Container(
                            width: 72, height: 72,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE53935),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFE53935).withOpacity(0.5),
                                  blurRadius: 20,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: const Icon(Icons.call_end, color: Colors.white, size: 32),
                          ),
                        ),
                        // Caméra
                        _RoundButton(
                          icon: _cameraOff ? Icons.videocam_off : Icons.videocam,
                          backgroundColor: _cameraOff
                              ? Colors.redAccent.withOpacity(0.3)
                              : Colors.white.withOpacity(0.15),
                          iconColor: _cameraOff ? Colors.redAccent : Colors.white,
                          onTap: _toggleCamera,
                          label: _cameraOff ? AppI18n.instance.t('doc_cam_off') : AppI18n.instance.t('doc_camera'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRemoteView() {
    if (_remoteUid != null) {
      return AgoraVideoView(
        controller: VideoViewController.remote(
          rtcEngine: _engine!,
          canvas: VideoCanvas(uid: _remoteUid),
          connection: RtcConnection(channelId: _channelFor(widget.appointmentId ?? '')),
        ),
      );
    }
    // Pas encore de patient connecté
    return Container(
      color: const Color(0xFF0D1220),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 100, height: 100,
              decoration: BoxDecoration(
                color: const Color(0xFF1A2035),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF00A884), width: 2),
              ),
              child: const Icon(Icons.person, color: Colors.white54, size: 50),
            ),
            const SizedBox(height: 20),
            Text(
              AppI18n.instance.t('doc_waiting_patient'),
              style: GoogleFonts.outfit(color: Colors.white54, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocalView() {
    if (_engine == null || !_localUserJoined) {
      return Container(color: const Color(0xFF1A2035));
    }
    return AgoraVideoView(
      controller: VideoViewController(
        rtcEngine: _engine!,
        canvas: const VideoCanvas(uid: 0),
      ),
    );
  }
}

// ── Widgets helpers ──────────────────────────────────────────────────────────

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.onTap,
    required this.label,
    required this.backgroundColor,
    required this.iconColor,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String label;
  final Color backgroundColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56, height: 56,
            decoration: BoxDecoration(
              color: backgroundColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 26),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: GoogleFonts.outfit(color: Colors.white60, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _ControlChip extends StatelessWidget {
  const _ControlChip({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active
              ? Colors.white.withOpacity(0.12)
              : Colors.redAccent.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? Colors.white24 : Colors.redAccent.withOpacity(0.4),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: active ? Colors.white70 : Colors.redAccent, size: 16),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.outfit(
                color: active ? Colors.white70 : Colors.redAccent,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
