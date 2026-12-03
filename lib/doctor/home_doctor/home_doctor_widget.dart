import '/components/nav_bar_doctor_widget.dart';
import '/components/verification_pending_banner.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/components/header_waves_background.dart';
import '/components/theme_toggle_button.dart';
import '/components/log_out_widget.dart';
import '/components/stateitem_widget.dart';
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/flutter_flow/app_i18n.dart';
import 'dart:ui';
import '/index.dart';
import '/auth/role_guard.dart';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'home_doctor_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import '/auth/firebase_auth/auth_util.dart';
import '/components/avatar_image_widget.dart';
import '/components/notification_bell_widget.dart';
import '/backend/notification_service.dart';
import '/components/establishment_invitations_widget.dart';
import '/components/establishment_workspace_widget.dart';
export 'home_doctor_model.dart';

class HomeDoctorWidget extends StatefulWidget {
  const HomeDoctorWidget({super.key});

  static String routeName = 'HomeDoctor';
  static String routePath = '/homeDoctor';

  @override
  State<HomeDoctorWidget> createState() => _HomeDoctorWidgetState();
}

class _HomeDoctorWidgetState extends State<HomeDoctorWidget> {
  late HomeDoctorModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  String _revenuePeriod = 'semaine'; // 'jour', 'semaine', 'mois', 'annee'
  String _chartMetric = 'revenus'; // 'revenus' ou 'rdv'
  String _doctorServiceTab = 'services'; // 'services' ou 'examens'

  Stream<DocumentSnapshot<Map<String, dynamic>>>? _userStream;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _appointmentsStream;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _prescriptionsStream;
  String? _lastLoadedUid;
  String _patientSearchQuery = '';
  final _patientSearchController = TextEditingController();

  DateTime? _parseDocApptDate(Map<String, dynamic> a) {
    // Vraie date de la visite, avec l'heure du créneau (« 8h - 10h » ou « 14:30 »).
    final visit = a['appointment_date'];
    if (visit is Timestamp) {
      final d = visit.toDate();
      final time = RegExp(r'(\d{1,2})\s*[:hH](\d{2})?').firstMatch((a['time_slot'] ?? '').toString());
      if (time == null) return d;
      return DateTime(d.year, d.month, d.day, int.parse(time.group(1)!), int.tryParse(time.group(2) ?? '') ?? 0);
    }
    final dt = a['dateTime'];
    if (dt is Timestamp) return dt.toDate();
    if (dt is DateTime) return dt;
    final dayRaw = (a['day'] as String?)?.trim() ?? '';
    if (dayRaw.isNotEmpty) {
      int hour = 0;
      int minute = 0;
      final matchTime = RegExp(r'(\d{1,2})[:hH](\d{2})').firstMatch(dayRaw);
      if (matchTime != null) {
        hour = int.tryParse(matchTime.group(1)!) ?? 0;
        minute = int.tryParse(matchTime.group(2)!) ?? 0;
      }
      final matchFr = RegExp(r'(\d{1,2})/(\d{1,2})/(\d{4})').firstMatch(dayRaw);
      if (matchFr != null) {
        final d = int.tryParse(matchFr.group(1)!);
        final m = int.tryParse(matchFr.group(2)!);
        final y = int.tryParse(matchFr.group(3)!);
        if (d != null && m != null && y != null) return DateTime(y, m, d, hour, minute);
      }
      final matchIso = RegExp(r'(\d{4})-(\d{1,2})-(\d{1,2})').firstMatch(dayRaw);
      if (matchIso != null) {
        final y = int.tryParse(matchIso.group(1)!);
        final m = int.tryParse(matchIso.group(2)!);
        final d = int.tryParse(matchIso.group(3)!);
        if (y != null && m != null && d != null) return DateTime(y, m, d, hour, minute);
      }
    }
    final ca = a['created_at'];
    if (ca is Timestamp) return ca.toDate();
    if (ca is DateTime) return ca;
    return null;
  }

  void _initStreams() {
    final uid = currentUserUid;
    if (uid.isNotEmpty && uid != _lastLoadedUid) {
      _lastLoadedUid = uid;
      _userStream = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .snapshots();
      _appointmentsStream = FirebaseFirestore.instance
          .collection('appointments')
          .where(Filter.or(Filter('doctor_id', isEqualTo: currentUserUid), Filter('doctor_uid', isEqualTo: currentUserUid)))
          .snapshots();
      _prescriptionsStream = FirebaseFirestore.instance
          .collection('prescriptions')
          .where('doctor_uid', isEqualTo: uid)
          .snapshots();
    } else if (uid.isEmpty) {
      _lastLoadedUid = null;
      _userStream = null;
      _appointmentsStream = null;
      _prescriptionsStream = null;
    }
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => HomeDoctorModel());

    _initStreams();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Garde-fou : cet espace est reserve aux comptes medecins.
      await guardRole(context, 'medecin');
    });
  }

  Future<void> _setAvailability(bool available, {String? reason, String? returnTime}) async {
    final uid = currentUserUid;
    if (uid.isEmpty) return;

    final updatePayload = <String, dynamic>{
      'is_available': available,
      'unavailability_reason': available ? null : (reason ?? ''),
      'available_at': available ? null : (returnTime ?? ''),
      'updated_at': FieldValue.serverTimestamp(),
    };

    if (!available) {
      updatePayload['unavailable_since'] = FieldValue.serverTimestamp();
    }

    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set(updatePayload, SetOptions(merge: true));
      await FirebaseFirestore.instance.collection('practitioners').doc(uid).set(updatePayload, SetOptions(merge: true));
      safeSetState(() => _model.switchValue = available);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              available
                  ? 'Vous êtes de nouveau visible et disponible pour les patients.'
                  : 'Statut mis à jour : Indisponible ($reason).',
            ),
            backgroundColor: available ? const Color(0xFF00A884) : const Color(0xFFE53935),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la mise à jour : $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _showUnavailabilityDialog(BuildContext context) async {
    final reasonController = TextEditingController();
    final returnTimeController = TextEditingController();
    String selectedReason = 'En consultation';
    reasonController.text = selectedReason;

    final reasonsList = [
      'En consultation',
      'Congé / Repos',
      'Urgence chirurgicale',
      'En déplacement',
      'Autre',
    ];

    final timesList = [
      'Dans 1 heure',
      'Dans 2 heures',
      'Cet après-midi (14h00)',
      'Demain matin (08h00)',
      'Lundi prochain',
    ];

    await showModalBottomSheet3D(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
          ),
          padding: EdgeInsets.only(
            left: 20.0,
            right: 20.0,
            top: 20.0,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20.0,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEBEE),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.event_busy_rounded, color: Color(0xFFE53935), size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Définir votre indisponibilité',
                            style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'Informez vos patients de votre absence et heure de retour.',
                            style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  'Motif de l\'indisponibilité',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: reasonsList.map((r) {
                    final isSel = selectedReason == r;
                    return ChoiceChip(
                      label: Text(r, style: GoogleFonts.outfit(fontSize: 11, color: isSel ? Colors.white : Colors.black87, fontWeight: isSel ? FontWeight.bold : FontWeight.normal)),
                      selected: isSel,
                      selectedColor: const Color(0xFFE53935),
                      backgroundColor: Colors.grey.shade100,
                      onSelected: (_) {
                        setModalState(() {
                          selectedReason = r;
                          reasonController.text = r;
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Field3D(child: TextField(
                  controller: reasonController,
                  decoration: InputDecoration(
                    labelText: 'Préciser le motif',
                    labelStyle: GoogleFonts.outfit(fontSize: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                )),
                const SizedBox(height: 20),
                Text(
                  'Moment où vous redeviendrez disponible',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: timesList.map((t) {
                    final isSel = returnTimeController.text == t;
                    return ChoiceChip(
                      label: Text(t, style: GoogleFonts.outfit(fontSize: 11, color: isSel ? Colors.white : Colors.black87, fontWeight: isSel ? FontWeight.bold : FontWeight.normal)),
                      selected: isSel,
                      selectedColor: const Color(0xFF007560),
                      backgroundColor: Colors.grey.shade100,
                      onSelected: (_) {
                        setModalState(() {
                          returnTimeController.text = t;
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Field3D(child: TextField(
                  controller: returnTimeController,
                  decoration: InputDecoration(
                    labelText: 'Date / Heure de retour prévue',
                    hintText: 'Ex: Demain à 14h00',
                    suffixIcon: IconButton3D(
                      icon: const Icon(Icons.calendar_today_rounded, size: 20),
                      onPressed: () async {
                        final pickedDate = await showDatePicker(
                          context: ctx,
                          initialDate: DateTime.now(),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                        );
                        if (pickedDate != null) {
                          final pickedTime = await showTimePicker(
                            context: ctx,
                            initialTime: const TimeOfDay(hour: 8, minute: 0),
                          );
                          final timeStr = pickedTime != null ? ' à ${pickedTime.format(ctx)}' : '';
                          setModalState(() {
                            returnTimeController.text = '${pickedDate.day.toString().padLeft(2, '0')}/${pickedDate.month.toString().padLeft(2, '0')}/${pickedDate.year}$timeStr';
                          });
                        }
                      },
                    ),
                    labelStyle: GoogleFonts.outfit(fontSize: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                )),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton3D(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text('Annuler', style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: Colors.grey.shade700)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton3D(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          final reason = reasonController.text.trim().isNotEmpty ? reasonController.text.trim() : 'Non spécifié';
                          final returnTime = returnTimeController.text.trim().isNotEmpty ? returnTimeController.text.trim() : 'Non précisé';
                          await _setAvailability(false, reason: reason, returnTime: returnTime);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE53935),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text('Confirmer indisponible', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  
  Future<void> _changeDoctorPhoto(BuildContext context) async {
    try {
      final picker = ImagePicker();
      final XFile? pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 65,
        maxWidth: 256,
        maxHeight: 256,
      );
      if (pickedFile == null) return;

      if (!context.mounted) return;

      // Afficher le loader
      showDialog3D(
        context: context,
        barrierDismissible: false,
        builder: (_) => Center(
          child: Container(
            padding: EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(
                    FlutterFlowTheme.of(context).primary,
                  ),
                ),
                SizedBox(height: 16),
                Text('Envoi de la photo en cours...', style: GoogleFonts.outfit(fontSize: 14)),
              ],
            ),
          ),
        ),
      );

      // Lire les bytes de l'image
      final bytes = await pickedFile.readAsBytes();
      final uid = currentUserUid;
      String finalPhotoUrl = '';

      // Sur Web (localhost), Firebase Storage déclenche des erreurs CORS et des retries infinis dans la console JS.
      // On encode directement en Data URI Base64 ultra-léger (256x256 ~ 15 KB).
      // Sur mobile natif (Android / iOS), on utilise Firebase Storage avec fallback Base64.
      if (kIsWeb) {
        final base64String = base64Encode(bytes);
        finalPhotoUrl = 'data:image/jpeg;base64,$base64String';
      } else {
        try {
          final storageRef = FirebaseStorage.instance
              .ref()
              .child('doctor_photos')
              .child('$uid.jpg');

          final uploadTask = storageRef.putData(
            bytes,
            SettableMetadata(contentType: 'image/jpeg'),
          );

          final snapshot = await uploadTask;
          finalPhotoUrl = await snapshot.ref.getDownloadURL();
        } catch (storageErr) {
          final base64String = base64Encode(bytes);
          finalPhotoUrl = 'data:image/jpeg;base64,$base64String';
        }
      }

      // Sauvegarder dans users et practitioners
      final updateData = {
        'photo_url': finalPhotoUrl,
        'photoUrl': finalPhotoUrl,
        'updated_at': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set(updateData, SetOptions(merge: true));

      await FirebaseFirestore.instance
          .collection('practitioners')
          .doc(uid)
          .set(updateData, SetOptions(merge: true));

      // Mise à jour Auth photo si URL http
      if (!finalPhotoUrl.startsWith('data:')) {
        try {
          await currentUser?.updatePhotoURL(finalPhotoUrl);
        } catch (_) {}
      }

      // Rafraîchir les streams
      _lastLoadedUid = null;
      _initStreams();

      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Photo mise à jour avec succès !'),
            backgroundColor: Color(0xFF00A884),
          ),
        );
      }
      safeSetState(() {});
    } catch (e) {
      if (context.mounted) {
        try { Navigator.of(context, rootNavigator: true).pop(); } catch (_) {}
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du changement de photo : $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }


  Future<void> _editDoctorInfoDialog(BuildContext context, Map<String, dynamic>? data) async {
    final currentName = (data?['displayName'] as String?)?.trim().isNotEmpty == true
        ? data!['displayName'] as String
        : ((data?['display_name'] as String?)?.trim().isNotEmpty == true
            ? data!['display_name'] as String
            : currentUserDisplayName);
    final nameController = TextEditingController(text: currentName);
    final specialtyController = TextEditingController(
      text: (data?['specialty'] as String?) ?? 'Medecin Praticien',
    );
    final bioController = TextEditingController(
      text: (data?['bio'] as String?) ?? 'Praticien medical certifie sur Allo Docteur.',
    );
    final feeCabinetController = TextEditingController(
      text: (data?['feeClinic'] ?? data?['feeCabinet'])?.toString() ?? '15000',
    );
    final feeTeleconsultController = TextEditingController(
      text: data?['feeTeleconsult']?.toString() ?? '2000',
    );
    final feeHomeController = TextEditingController(
      text: data?['feeHome']?.toString() ?? '2000',
    );
    final rawDocLangs = (data?['languages'] as String?) ?? '';
    final availableDoctorLangs = ['Français', 'Anglais'];
    // Replie les accents pour qu'une langue déjà enregistrée sans accent (bug passé)
    // corresponde quand même à la puce correspondante, au lieu de rester doublée.
    String foldAccents(String s) => s
        .toLowerCase()
        .replaceAll(RegExp('[éèêë]'), 'e')
        .replaceAll(RegExp('[àâ]'), 'a')
        .replaceAll('ç', 'c');
    final List<String> selectedDoctorLangs = rawDocLangs.isNotEmpty
        ? rawDocLangs.split(RegExp(r'[,;•\n/|]')).map((e) => e.trim()).where((e) => e.isNotEmpty).map((raw) {
            final match = availableDoctorLangs.firstWhere(
              (known) => foldAccents(known) == foldAccents(raw),
              orElse: () => raw,
            );
            return match;
          }).toSet().toList()
        : [];
    final slotsController = TextEditingController(
      text: (data?['slots'] as String?) ?? '8h - 14h',
    );

    final rawStatus = ((data?['status'] as String?) ?? '').toLowerCase().trim();
    bool isValidatedChoice = rawStatus == 'valide' ||
        rawStatus == 'validé' ||
        rawStatus == 'active' ||
        rawStatus == 'approuve' ||
        rawStatus == 'approuvé' ||
        rawStatus == 'approved' ||
        data?['isValidated'] == true;

    bool isSaving = false;

    await showModalBottomSheet3D(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          padding: EdgeInsets.only(
            top: 20,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          decoration: BoxDecoration(
            color: FlutterFlowTheme.of(ctx).secondaryBackground,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Modifier mes informations',
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: FlutterFlowTheme.of(ctx).primaryText,
                      ),
                    ),
                    IconButton3D(
                      icon: Icon(Icons.close),
                      onPressed: () => Navigator.pop(modalCtx),
                    ),
                  ],
                ),
                SizedBox(height: 14),
                Field3D(child: TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Nom et Prénom',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                )),
                SizedBox(height: 12),
                Field3D(child: TextField(
                  controller: specialtyController,
                  decoration: InputDecoration(
                    labelText: 'Spécialité médicale',
                    prefixIcon: Icon(Icons.medical_services_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                )),
                SizedBox(height: 12),
                Field3D(child: TextField(
                  controller: bioController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'À propos de vous (Bio)',
                    prefixIcon: Icon(Icons.info_outline),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                )),
                SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Field3D(child: TextField(
                        controller: feeCabinetController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Au cabinet (F CFA)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      )),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Field3D(child: TextField(
                        controller: feeTeleconsultController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Téléconsult. (F CFA)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      )),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Field3D(child: TextField(
                        controller: feeHomeController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'À domicile (F CFA)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      )),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Langues parlées :',
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF0D2B1F),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: availableDoctorLangs.map((lang) {
                    final isSel = selectedDoctorLangs.contains(lang);
                    return FilterChip(
                      label: Text(lang, style: GoogleFonts.outfit(fontSize: 12, fontWeight: isSel ? FontWeight.bold : FontWeight.w500)),
                      selected: isSel,
                      selectedColor: const Color(0xFFE8F7F2),
                      checkmarkColor: const Color(0xFF0F8A7E),
                      onSelected: (val) {
                        setModalState(() {
                          if (val) {
                            selectedDoctorLangs.add(lang);
                          } else {
                            selectedDoctorLangs.remove(lang);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                SizedBox(height: 12),
                Field3D(child: TextField(
                  controller: slotsController,
                  decoration: InputDecoration(
                    labelText: 'Créneaux & Horaires (ex: 8h - 14h)',
                    prefixIcon: Icon(Icons.schedule),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                )),
                SizedBox(height: 14),
                // Statut de validation (géré uniquement par l'administrateur)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isValidatedChoice ? Color(0xFFE8F8F0) : Color(0xFFFFF7E6),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isValidatedChoice ? Color(0xFF00A884) : Color(0xFFE67E22),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isValidatedChoice ? Icons.verified_rounded : Icons.pending_outlined,
                        color: isValidatedChoice ? Color(0xFF00A884) : Color(0xFFE67E22),
                        size: 22,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isValidatedChoice ? 'Compte validé par l\'administrateur' : 'Compte en attente de validation',
                              style: GoogleFonts.outfit(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: isValidatedChoice ? Color(0xFF00A884) : Color(0xFFE67E22),
                              ),
                            ),
                            Text(
                              isValidatedChoice
                                  ? 'Votre compte médecin est actif et visible pour les patients.'
                                  : 'La validation est réservée à l\'administrateur pour des raisons de conformité.',
                              style: GoogleFonts.outfit(
                                fontSize: 11,
                                color: FlutterFlowTheme.of(ctx).secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton3D.icon(
                    icon: isSaving
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : Icon(Icons.check, color: Colors.white),
                    label: Text(
                      isSaving ? 'Enregistrement...' : 'Enregistrer les modifications',
                      style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: FlutterFlowTheme.of(ctx).tertiary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: isSaving
                        ? null
                        : () async {
                            final uid = currentUserUid.isNotEmpty ? currentUserUid : (currentUser?.uid ?? '');
                            if (uid.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Erreur: utilisateur non connecté')),
                              );
                              return;
                            }
                            setModalState(() => isSaving = true);
                            try {
                              final existingStatus = (data?['status'] as String?) ?? 'en_attente';
                              final existingIsValidated = data?['isValidated'] ?? (existingStatus == 'valide' || existingStatus == 'validé' || existingStatus == 'active');

                              final updatePayload = {
                                'displayName': nameController.text.trim(),
                                'display_name': nameController.text.trim(),
                                'specialty': specialtyController.text.trim(),
                                'bio': bioController.text.trim(),
                                'feeCabinet': feeCabinetController.text.trim(),
                                'feeClinic': feeCabinetController.text.trim(),
                                'feeTeleconsult': feeTeleconsultController.text.trim(),
                                'feeHome': feeHomeController.text.trim(),
                                'languages': selectedDoctorLangs.join(', '),
                                'slots': slotsController.text.trim(),
                                'status': existingStatus,
                                'isValidated': existingIsValidated,
                                'updated_at': FieldValue.serverTimestamp(),
                              };

                              await FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(uid)
                                  .set(updatePayload, SetOptions(merge: true));

                              await FirebaseFirestore.instance
                                  .collection('User')
                                  .doc(uid)
                                  .set(updatePayload, SetOptions(merge: true));

                              await FirebaseFirestore.instance
                                  .collection('practitioners')
                                  .doc(uid)
                                  .set(updatePayload, SetOptions(merge: true));

                              try {
                                await currentUser?.updateDisplayName(nameController.text.trim());
                              } catch (_) {}

                              _lastLoadedUid = null;
                              _initStreams();

                              if (ctx.mounted) Navigator.pop(modalCtx);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Informations enregistrées avec succès !'),
                                    backgroundColor: Color(0xFF00A884),
                                  ),
                                );
                              }
                              safeSetState(() {});
                            } catch (err) {
                              setModalState(() => isSaving = false);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Erreur lors de l\'enregistrement : $err'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            }
                          },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  
  Future<void> _showEditDoctorScheduleDialog(BuildContext context, Map<String, dynamic>? data) async {
    final currentSlots = (data?['slots'] as String?)?.trim().isNotEmpty == true
        ? (data!['slots'] as String).trim()
        : ((data?['hours'] as String?)?.trim().isNotEmpty == true
            ? (data!['hours'] as String).trim()
            : '8h - 12h');
    final slotsController = TextEditingController(text: currentSlots);

    final List<String> allDays = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    List<String> selectedDays = [];
    final rawDays = data?['available_days'] ?? data?['days'];
    if (rawDays is List) {
      selectedDays = rawDays.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList();
    } else if (rawDays is String && rawDays.trim().isNotEmpty) {
      selectedDays = rawDays.split(RegExp(r'[,;•\n/|]')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    }
    if (selectedDays.isEmpty) {
      selectedDays = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven'];
    }

    bool isAvailable = data?['is_available'] ?? data?['isAvailable'] ?? true;
    String consultationDuration = (data?['consultation_duration'] as String?) ?? '30 min';
    final List<String> durationOptions = ['15 min', '20 min', '30 min', '45 min', '1h'];

    final List<String> presetSlots = [
      '8h - 12h',
      '8h - 14h',
      '8h - 18h',
      '14h - 18h',
      '9h - 17h',
      '24h / 24h',
    ];

    bool isSaving = false;

    await showModalBottomSheet3D(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          padding: EdgeInsets.only(
            top: 20,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          decoration: BoxDecoration(
            color: FlutterFlowTheme.of(ctx).secondaryBackground,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F8A7E).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.schedule_rounded, color: Color(0xFF0F8A7E), size: 22),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Créneaux & Disponibilités',
                              style: GoogleFonts.outfit(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: FlutterFlowTheme.of(ctx).primaryText,
                              ),
                            ),
                            Text(
                              'Vos horaires et jours de consultation',
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                color: FlutterFlowTheme.of(ctx).secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    IconButton3D(
                      icon: Icon(Icons.close, color: FlutterFlowTheme.of(ctx).secondaryText),
                      onPressed: () => Navigator.pop(modalCtx),
                    ),
                  ],
                ),
                const Divider(height: 24),

                // Statut de disponibilité en direct
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isAvailable ? const Color(0xFFE8F8F0) : const Color(0xFFFFF3CD),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isAvailable ? const Color(0xFF00A884) : const Color(0xFFE67E22),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isAvailable ? Icons.check_circle_rounded : Icons.pause_circle_filled_rounded,
                        color: isAvailable ? const Color(0xFF00A884) : const Color(0xFFE67E22),
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isAvailable ? 'Disponible pour consultations' : 'En pause / Indisponible',
                              style: GoogleFonts.outfit(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: isAvailable ? const Color(0xFF00A884) : const Color(0xFFE67E22),
                              ),
                            ),
                            Text(
                              isAvailable
                                  ? 'Visible et réservable par les patients'
                                  : 'Votre profil indiquera temporairement indisponible',
                              style: GoogleFonts.outfit(
                                fontSize: 11,
                                color: FlutterFlowTheme.of(ctx).secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: isAvailable,
                        activeColor: const Color(0xFF00A884),
                        onChanged: (val) {
                          setModalState(() => isAvailable = val);
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // Plage Horaires
                Text(
                  'Plage Horaire / Créneau de travail :',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: FlutterFlowTheme.of(ctx).primaryText,
                  ),
                ),
                const SizedBox(height: 8),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: presetSlots.map((preset) {
                    final isSel = slotsController.text.trim() == preset;
                    return ChoiceChip(
                      label: Text(
                        preset,
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
                          color: isSel ? Colors.white : FlutterFlowTheme.of(ctx).primaryText,
                        ),
                      ),
                      selected: isSel,
                      selectedColor: const Color(0xFF0F8A7E),
                      backgroundColor: FlutterFlowTheme.of(ctx).primaryBackground,
                      onSelected: (val) {
                        if (val) {
                          setModalState(() {
                            slotsController.text = preset;
                          });
                        }
                      },
                    );
                  }).toList(),
                ),

                const SizedBox(height: 10),

                Field3D(child: TextField(
                  controller: slotsController,
                  decoration: InputDecoration(
                    labelText: 'Horaire personnalisé (ex: 8h - 12h ou sur rendez-vous)',
                    prefixIcon: const Icon(Icons.schedule, color: Color(0xFF0F8A7E)),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                  onChanged: (_) => setModalState(() {}),
                )),

                const SizedBox(height: 18),

                // Jours de disponibilité
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Jours de consultation :',
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: FlutterFlowTheme.of(ctx).primaryText,
                      ),
                    ),
                    Row(
                      children: [
                        InkWell(
                          onTap: () {
                            setModalState(() {
                              selectedDays = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven'];
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F8A7E).withOpacity(0.08),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Lun-Ven',
                              style: GoogleFonts.outfit(fontSize: 11, color: const Color(0xFF0F8A7E), fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () {
                            setModalState(() {
                              selectedDays = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam'];
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F8A7E).withOpacity(0.08),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Lun-Sam',
                              style: GoogleFonts.outfit(fontSize: 11, color: const Color(0xFF0F8A7E), fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () {
                            setModalState(() {
                              selectedDays = List.from(allDays);
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F8A7E).withOpacity(0.08),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Tous',
                              style: GoogleFonts.outfit(fontSize: 11, color: const Color(0xFF0F8A7E), fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: allDays.map((day) {
                    final isSel = selectedDays.contains(day);
                    return FilterChip(
                      label: Text(
                        day,
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
                          color: isSel ? Colors.white : FlutterFlowTheme.of(ctx).primaryText,
                        ),
                      ),
                      selected: isSel,
                      selectedColor: const Color(0xFF0F8A7E),
                      backgroundColor: FlutterFlowTheme.of(ctx).primaryBackground,
                      checkmarkColor: Colors.white,
                      onSelected: (val) {
                        setModalState(() {
                          if (val) {
                            selectedDays.add(day);
                          } else {
                            selectedDays.remove(day);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),

                const SizedBox(height: 18),

                // Durée de consultation
                Text(
                  'Durée moyenne d\'une consultation :',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: FlutterFlowTheme.of(ctx).primaryText,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: durationOptions.map((dur) {
                    final isSel = consultationDuration == dur;
                    return ChoiceChip(
                      label: Text(
                        dur,
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
                          color: isSel ? Colors.white : FlutterFlowTheme.of(ctx).primaryText,
                        ),
                      ),
                      selected: isSel,
                      selectedColor: const Color(0xFF0F8A7E),
                      backgroundColor: FlutterFlowTheme.of(ctx).primaryBackground,
                      onSelected: (val) {
                        if (val) {
                          setModalState(() => consultationDuration = dur);
                        }
                      },
                    );
                  }).toList(),
                ),

                const SizedBox(height: 24),

                // Bouton Enregistrer
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton3D.icon(
                    icon: isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.check, color: Colors.white),
                    label: Text(
                      isSaving ? 'Enregistrement...' : 'Enregistrer mes disponibilités',
                      style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F8A7E),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: isSaving
                        ? null
                        : () async {
                            final uid = currentUserUid.isNotEmpty ? currentUserUid : (currentUser?.uid ?? '');
                            if (uid.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Erreur: utilisateur non connecté')),
                              );
                              return;
                            }

                            final finalSlots = slotsController.text.trim().isNotEmpty
                                ? slotsController.text.trim()
                                : '8h - 12h';

                            setModalState(() => isSaving = true);
                            try {
                              final updatePayload = {
                                'slots': finalSlots,
                                'hours': finalSlots,
                                'horaires': finalSlots,
                                'schedule': finalSlots,
                                'available_days': selectedDays,
                                'days': selectedDays.join(', '),
                                'is_available': isAvailable,
                                'isAvailable': isAvailable,
                                'consultation_duration': consultationDuration,
                                'updated_at': FieldValue.serverTimestamp(),
                              };

                              await FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(uid)
                                  .set(updatePayload, SetOptions(merge: true));

                              await FirebaseFirestore.instance
                                  .collection('User')
                                  .doc(uid)
                                  .set(updatePayload, SetOptions(merge: true));

                              await FirebaseFirestore.instance
                                  .collection('practitioners')
                                  .doc(uid)
                                  .set(updatePayload, SetOptions(merge: true));

                              _lastLoadedUid = null;
                              _initStreams();

                              if (ctx.mounted) Navigator.pop(modalCtx);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Créneaux et disponibilités mis à jour avec succès !'),
                                    backgroundColor: Color(0xFF00A884),
                                  ),
                                );
                              }
                              safeSetState(() {});
                            } catch (err) {
                              setModalState(() => isSaving = false);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Erreur lors de l\'enregistrement : $err'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            }
                          },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showEditDoctorFeesDialog(BuildContext context, Map<String, dynamic>? data) async {
    final feeCabinetController = TextEditingController(
      text: (data?['feeClinic'] ?? data?['feeCabinet'])?.toString() ?? '15000',
    );
    final feeTeleconsultController = TextEditingController(
      text: data?['feeTeleconsult']?.toString() ?? '2000',
    );
    final feeHomeController = TextEditingController(
      text: data?['feeHome']?.toString() ?? '2000',
    );
    bool isSaving = false;

    await showModalBottomSheet3D(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          padding: EdgeInsets.only(
            top: 20,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          decoration: BoxDecoration(
            color: FlutterFlowTheme.of(ctx).secondaryBackground,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: FlutterFlowTheme.of(ctx).tertiary.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.payments_rounded, color: FlutterFlowTheme.of(ctx).tertiary, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tarifs des consultations',
                              style: GoogleFonts.outfit(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: FlutterFlowTheme.of(ctx).primaryText,
                              ),
                            ),
                            Text(
                              'Fixez vos tarifs pour téléconsultations et visites',
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                color: FlutterFlowTheme.of(ctx).secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    IconButton3D(
                      icon: Icon(Icons.close, color: FlutterFlowTheme.of(ctx).secondaryText),
                      onPressed: () => Navigator.pop(modalCtx),
                    ),
                  ],
                ),
                const Divider(height: 24),

                Field3D(child: TextField(
                  controller: feeCabinetController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Tarif Consultation au cabinet (F CFA)',
                    prefixIcon: Icon(Icons.medical_services_outlined, color: FlutterFlowTheme.of(ctx).tertiary),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                )),
                const SizedBox(height: 14),

                Field3D(child: TextField(
                  controller: feeTeleconsultController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Tarif Téléconsultation (F CFA)',
                    prefixIcon: Icon(Icons.local_hospital_outlined, color: FlutterFlowTheme.of(ctx).tertiary),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                )),
                const SizedBox(height: 14),

                Field3D(child: TextField(
                  controller: feeHomeController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Tarif Consultation à domicile (F CFA)',
                    prefixIcon: Icon(Icons.home_outlined, color: FlutterFlowTheme.of(ctx).tertiary),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                )),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton3D.icon(
                    icon: isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.check, color: Colors.white),
                    label: Text(
                      isSaving ? 'Enregistrement...' : 'Enregistrer les tarifs',
                      style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: FlutterFlowTheme.of(ctx).tertiary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: isSaving
                        ? null
                        : () async {
                            final uid = currentUserUid.isNotEmpty ? currentUserUid : (currentUser?.uid ?? '');
                            if (uid.isEmpty) return;
                            setModalState(() => isSaving = true);
                            try {
                              final updatePayload = {
                                'feeCabinet': feeCabinetController.text.trim(),
                                'feeClinic': feeCabinetController.text.trim(),
                                'feeTeleconsult': feeTeleconsultController.text.trim(),
                                'feeHome': feeHomeController.text.trim(),
                                'updated_at': FieldValue.serverTimestamp(),
                              };
                              await FirebaseFirestore.instance.collection('users').doc(uid).set(updatePayload, SetOptions(merge: true));
                              await FirebaseFirestore.instance.collection('User').doc(uid).set(updatePayload, SetOptions(merge: true));
                              await FirebaseFirestore.instance.collection('practitioners').doc(uid).set(updatePayload, SetOptions(merge: true));

                              _lastLoadedUid = null;
                              _initStreams();

                              if (ctx.mounted) Navigator.pop(modalCtx);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Tarifs enregistrés avec succès !'),
                                    backgroundColor: Color(0xFF00A884),
                                  ),
                                );
                              }
                              safeSetState(() {});
                            } catch (err) {
                              setModalState(() => isSaving = false);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Erreur : $err'), backgroundColor: Colors.red),
                                );
                              }
                            }
                          },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _initStreams();

    return ListenableBuilder(
      listenable: AppI18n.instance,
      builder: (context, _) {
    if (currentUserUid.isEmpty) {
      return Scaffold(
        key: scaffoldKey,
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
        body: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(
              FlutterFlowTheme.of(context).primary,
            ),
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          flexibleSpace: const HeaderWavesBackground(),
          automaticallyImplyLeading: false,
          title: Column(
            mainAxisSize: MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.max,
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 42.0,
                        height: 42.0,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.12),
                              blurRadius: 6.0,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(4.0),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(21.0),
                          child: Image.asset(
                            'assets/images/Logo_Mini-removebg-preview.png',
                            width: 34.0,
                            height: 34.0,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      Text(
                        'Allô Docteur',
                        style: FlutterFlowTheme.of(context).titleLarge.override(
                              font: GoogleFonts.outfit(
                                fontWeight: FontWeight.bold,
                                fontStyle: FlutterFlowTheme.of(context)
                                    .titleLarge
                                    .fontStyle,
                              ),
                              color: Colors.white,
                              fontSize: 18.0,
                              letterSpacing: 0.0,
                              fontWeight: FontWeight.bold,
                              fontStyle: FlutterFlowTheme.of(context)
                                  .titleLarge
                                  .fontStyle,
                              lineHeight: 1.4,
                            ),
                      ),
                    ].divide(SizedBox(width: 10.0)),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.max,
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                        NotificationBellWidget(iconColor: FlutterFlowTheme.of(context).onPrimary, size: 24.0),
                      FlutterFlowIconButton(
                        borderRadius: 10.0,
                        buttonSize: 40.0,
                        fillColor: FlutterFlowTheme.of(context).surface15,
                        icon: Icon(
                          Icons.logout_rounded,
                          color: FlutterFlowTheme.of(context).onPrimary,
                          size: 24.0,
                        ),
                        onPressed: () async {
                          await showModalBottomSheet3D(
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            enableDrag: false,
                            context: context,
                            builder: (context) {
                              return GestureDetector(
                                onTap: () {
                                  FocusScope.of(context).unfocus();
                                  FocusManager.instance.primaryFocus?.unfocus();
                                },
                                child: Padding(
                                  padding: MediaQuery.viewInsetsOf(context),
                                  child: LogOutWidget(),
                                ),
                              );
                            },
                          ).then((value) => safeSetState(() {}));
                        },
                      ),
                    ].divide(SizedBox(width: 8.0)),
                  ),
                ],
              ),
            ].divide(SizedBox(height: 10.0)),
          ),
          actions: [],
          centerTitle: false,
          elevation: 4.0,
        ),
        body: Container(
          height: double.infinity,
          child: Stack(
            alignment: AlignmentDirectional(0.0, -1.0),
            children: [
              SingleChildScrollView(
                child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: _userStream,
                  builder: (context, userSnap) {
                    final data = userSnap.data?.data();
                    final displayName = (data?['displayName'] as String?)?.trim().isNotEmpty == true
                        ? data!['displayName'] as String
                        : ((data?['display_name'] as String?)?.trim().isNotEmpty == true
                            ? data!['display_name'] as String
                            : (currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Docteur'));
                    final photoUrl = (data?['photoUrl'] as String?) ?? (data?['photo_url'] as String?) ?? currentUserPhoto;
                    final specialty = (data?['specialty'] as String?)?.trim().isNotEmpty == true
                        ? data!['specialty'] as String
                        : 'Medecin Praticien';
                    final rawStatus = ((data?['status'] as String?) ?? '').toLowerCase().trim();
                    final isValidated = rawStatus == 'valide' ||
                        rawStatus == 'validé' ||
                        rawStatus == 'active' ||
                        rawStatus == 'approuve' ||
                        rawStatus == 'approuvé' ||
                        rawStatus == 'approved' ||
                        rawStatus == 'confirme' ||
                        rawStatus == 'confirmé' ||
                        data?['isValidated'] == true ||
                        data?['is_validated'] == true;
                    final bioStr = data?['bio']?.toString().trim();
                    final bio = (bioStr != null && bioStr.isNotEmpty)
                        ? bioStr
                        : 'Praticien medical certifie sur Allo Docteur.';
                    final feeCabinetStr = data?['feeCabinet']?.toString().trim();
                    final feeCabinet = (feeCabinetStr != null && feeCabinetStr.isNotEmpty)
                        ? feeCabinetStr
                        : '15000';
                    final feeTeleStr = data?['feeTeleconsult']?.toString().trim();
                    final feeTeleconsult = (feeTeleStr != null && feeTeleStr.isNotEmpty)
                        ? feeTeleStr
                        : '2000';
                    final feeHomeStr = data?['feeHome']?.toString().trim();
                    final feeHome = (feeHomeStr != null && feeHomeStr.isNotEmpty)
                        ? feeHomeStr
                        : '2000';
                    final langStr = data?['languages']?.toString().trim();
                    final languages = (langStr != null && langStr.isNotEmpty)
                        ? langStr
                        : '';
                    final slotsStr = data?['slots']?.toString().trim();
                    final slots = (slotsStr != null && slotsStr.isNotEmpty)
                        ? slotsStr
                        : '8h - 14h';

                    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: _appointmentsStream,
                      builder: (context, aptSnap) {
                        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                          stream: _prescriptionsStream,
                          builder: (context, prescSnap) {
                            final allPrescs = prescSnap.data?.docs ?? [];
                            final doctorPrescs = allPrescs.where((doc) {
                              final p = doc.data();
                              final dUid = (p['doctor_uid'] as String?) ?? '';
                              final dName = (p['doctor_name'] as String?) ?? '';
                              if (dUid.isNotEmpty && currentUserUid.isNotEmpty && dUid == currentUserUid) return true;
                              if (dUid.isEmpty && dName.isNotEmpty && displayName.isNotEmpty && dName.toLowerCase() == displayName.toLowerCase()) return true;
                              return false;
                            }).toList();

                            final allApts = aptSnap.data?.docs ?? [];
                        // Filtrer les rendez-vous du medecin
                        final doctorApts = allApts.where((doc) {
                          final a = doc.data();
                          final docId = (a['doctor_id'] as String?) ?? '';
                          final docName = (a['doctor_name'] as String?) ?? '';
                          if (docId.isNotEmpty && currentUserUid.isNotEmpty && docId == currentUserUid) return true;
                          if (docId.isEmpty && docName.isNotEmpty && displayName.isNotEmpty && docName.toLowerCase() == displayName.toLowerCase()) return true;
                          return false;
                        }).toList();

                        // Trier par created_at descendant
                        doctorApts.sort((a, b) {
                          final tA = a.data()['created_at'];
                          final tB = b.data()['created_at'];
                          if (tA is Timestamp && tB is Timestamp) return tB.compareTo(tA);
                          return 0;
                        });

                        final rdvCount = doctorApts.where((d) {
                          final st = (d.data()['status'] as String? ?? '').toLowerCase();
                          return st != 'cancelled' && st != 'refused';
                        }).length;
                        final domicileCount = doctorApts.where((d) {
                          final a = d.data();
                          final st = (a['status'] as String? ?? '').toLowerCase();
                          if (st == 'cancelled' || st == 'refused') return false;
                          final mode = (a['consult_mode'] as String? ?? '').toLowerCase();
                          return mode.contains('domicile');
                        }).length;
                        final cabinetCount = doctorApts.where((d) {
                          final a = d.data();
                          final st = (a['status'] as String? ?? '').toLowerCase();
                          if (st == 'cancelled' || st == 'refused') return false;
                          final mode = (a['consult_mode'] as String? ?? '').toLowerCase();
                          return mode.contains('cabinet') || (!mode.contains('domicile') && !mode.contains('tele') && !mode.contains('visio'));
                        }).length;
                        final displayedApts = _patientSearchQuery.isEmpty
                            ? doctorApts
                            : doctorApts.where((doc) {
                                final apt = doc.data();
                                final pName = (apt['patient_name'] as String? ?? '').toLowerCase();
                                final mode = (apt['consult_mode'] as String? ?? '').toLowerCase();
                                final day = (apt['day'] as String? ?? '').toLowerCase();
                                final status = (apt['status'] as String? ?? '').toLowerCase();
                                return pName.contains(_patientSearchQuery) ||
                                    mode.contains(_patientSearchQuery) ||
                                    day.contains(_patientSearchQuery) ||
                                    status.contains(_patientSearchQuery);
                              }).toList();

                        return Column(
                          mainAxisSize: MainAxisSize.max,
                          children: [
                            const VerificationPendingBanner(),
                            // Sans ce message, une lecture refusée ressemble à « aucun rendez-vous ».
                            if (aptSnap.hasError)
                              Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Text(
                                  'Impossible de lire les rendez-vous : ${aptSnap.error}',
                                  style: const TextStyle(color: Colors.red),
                                ),
                              ),
                            // ─── INVITATIONS D'ÉTABLISSEMENT EN ATTENTE ───
                            const EstablishmentInvitationsWidget(),

                            // ─── ESPACE ÉTABLISSEMENT & GARDE (SI MEMBRE ACTIF) ───
                            const EstablishmentWorkspaceWidget(),

                            // ─── EN-TÊTE D'ACCUEIL MÉDECIN (INSPIRÉ DU DESIGN PATIENT) ───
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 4.0),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16.0),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFFFFFFFF), Color(0xFFF1FAF6)],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(20.0),
                                  border: Border.all(color: const Color(0xFFDCEEE6), width: 1.0),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF0F8A7E).withValues(alpha: 0.06),
                                      blurRadius: 14,
                                      offset: const Offset(0, 5),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                width: 7.0,
                                                height: 7.0,
                                                decoration: const BoxDecoration(
                                                  color: Color(0xFF00A884),
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(width: 6.0),
                                              Flexible(
                                                child: Text(
                                                  '${AppI18n.instance.t('hello')}, Dr. $displayName',
                                                  overflow: TextOverflow.ellipsis,
                                                  style: GoogleFonts.outfit(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: const Color(0xFF2D6A4F),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6.0),
                                          Text(
                                            AppI18n.instance.t('doc_welcome_headline'),
                                            style: GoogleFonts.outfit(
                                              color: const Color(0xFF0D3328),
                                              fontSize: 20.0,
                                              fontWeight: FontWeight.w900,
                                              height: 1.15,
                                              letterSpacing: -0.3,
                                            ),
                                          ),
                                          const SizedBox(height: 5.0),
                                          Text(
                                            AppI18n.instance.t('doc_welcome_subtitle'),
                                            style: GoogleFonts.outfit(
                                              color: const Color(0xFF4A6B5F),
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w500,
                                              height: 1.3,
                                            ),
                                          ),
                                          const SizedBox(height: 10.0),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
                                            decoration: BoxDecoration(
                                              color: (isValidated ? const Color(0xFF00A884) : const Color(0xFFE67E22))
                                                  .withValues(alpha: 0.12),
                                              borderRadius: BorderRadius.circular(20.0),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  isValidated ? Icons.verified_rounded : Icons.pending_outlined,
                                                  color: isValidated ? const Color(0xFF00A884) : const Color(0xFFE67E22),
                                                  size: 14.0,
                                                ),
                                                const SizedBox(width: 5.0),
                                                Flexible(
                                                  child: Text(
                                                    isValidated
                                                        ? '$specialty • ${AppI18n.instance.t('doc_account_validated')}'
                                                        : '$specialty • ${AppI18n.instance.t('doc_pending_validation')}',
                                                    overflow: TextOverflow.ellipsis,
                                                    style: GoogleFonts.outfit(
                                                      fontWeight: FontWeight.w600,
                                                      color: isValidated ? const Color(0xFF0E8A58) : const Color(0xFFE67E22),
                                                      fontSize: 11.5,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 14.0),
                                    InkWell(
                                      onTap: () => _changeDoctorPhoto(context),
                                      borderRadius: BorderRadius.circular(50.0),
                                      child: Stack(
                                        alignment: AlignmentDirectional(1.0, 1.0),
                                        children: [
                                          Container(
                                            width: 84.0,
                                            height: 84.0,
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              shape: BoxShape.circle,
                                              border: Border.all(color: const Color(0xFF0F8A7E).withValues(alpha: 0.2), width: 2.0),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black.withValues(alpha: 0.08),
                                                  blurRadius: 8,
                                                  offset: const Offset(0, 4),
                                                )
                                              ],
                                            ),
                                            child: Padding(
                                              padding: const EdgeInsets.all(3.0),
                                              child: ClipOval(
                                                child: AvatarImageWidget(
                                                  imageUrl: photoUrl,
                                                  width: 78.0,
                                                  height: 78.0,
                                                  fit: BoxFit.cover,
                                                  placeholder: Container(
                                                    width: 78.0,
                                                    height: 78.0,
                                                    decoration: BoxDecoration(
                                                      color: FlutterFlowTheme.of(context).primary,
                                                      shape: BoxShape.circle,
                                                    ),
                                                    alignment: Alignment.center,
                                                    child: Text(
                                                      displayName.isNotEmpty ? displayName[0].toUpperCase() : 'D',
                                                      style: GoogleFonts.outfit(
                                                        color: Colors.white,
                                                        fontSize: 32.0,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          Container(
                                            width: 28.0,
                                            height: 28.0,
                                            decoration: BoxDecoration(
                                              color: FlutterFlowTheme.of(context).primary,
                                              shape: BoxShape.circle,
                                              border: Border.all(color: Colors.white, width: 2.0),
                                            ),
                                            alignment: Alignment.center,
                                            child: const Icon(
                                              Icons.camera_alt,
                                              color: Colors.white,
                                              size: 14.0,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // â”€â”€â”€ STATISTIQUES EN TEMPS REEL â”€â”€â”€


                            // â”€â”€â”€ REVENUS & HONORAIRES (PAR SEMAINE ET PAR MOIS) â”€â”€â”€
                            // ─── DASHBOARD ANALYTIQUE COMPLET DU MÉDECIN ───
                            _buildDoctorExecutiveDashboard(doctorApts, doctorPrescs, feeTeleconsult, feeHome, feeCabinet),

                            Container(
                              width: double.infinity,
                              height: 100.0,
                              decoration: BoxDecoration(),
                            ),
                          ]
                              .divide(SizedBox(height: 16.0))
                              .addToStart(SizedBox(height: 24.0))
                              .addToEnd(SizedBox(height: 10.0)),
                        );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
              const Align(
                alignment: AlignmentDirectional(0.0, 1.0),
                child: NavBarDoctorWidget(),
              ),
            ],
          ),
        ),
      ),
    );
      },
    );
  }

  // REVENUS & HONORAIRES DU MÉDECIN (DIVISÉ PAR SEMAINE ET MOIS)
  // ══════════════════════════════════════════════════════════════════════════
  // DASHBOARD ANALYTIQUE COMPLET DU MÉDECIN (KPIs, COURBES, REVENUS, ORDONNANCES)
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildDoctorExecutiveDashboard(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> doctorApts,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> doctorPrescs,
    dynamic feeTeleconsultRaw,
    dynamic feeHomeRaw, [
    dynamic feeCabinetRaw,
  ]) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final startOfWeek = todayStart.subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 7));

    int _paidOf(Map<String, dynamic> a) {
      final v = a['amount_paid'];
      if (v is num) return v.toInt();
      return int.tryParse((v ?? '').toString().replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    }

    // Filtre selon la période sélectionnée
    bool isInSelectedPeriod(DateTime? date) {
      if (date == null) return false;
      if (_revenuePeriod == 'jour') {
        return (date.isAfter(todayStart.subtract(const Duration(seconds: 1))) || date.isAtSameMomentAs(todayStart)) &&
            date.isBefore(todayEnd.add(const Duration(seconds: 1)));
      } else if (_revenuePeriod == 'semaine') {
        return (date.isAfter(startOfWeek.subtract(const Duration(seconds: 1))) || date.isAtSameMomentAs(startOfWeek)) &&
            date.isBefore(endOfWeek);
      } else if (_revenuePeriod == 'mois') {
        return date.year == now.year && date.month == now.month;
      } else if (_revenuePeriod == 'annee') {
        return date.year == now.year;
      }
      return true;
    }

    // Consultations dont la date de visite est dans la période (revenus et courbe).
    final periodApts = doctorApts.where((doc) => isInSelectedPeriod(_parseDocApptDate(doc.data()))).toList();

    // Demandes à compter : reçues ou prévues dans la période, plus toutes celles à traiter.
    final periodRequests = doctorApts.where((doc) {
      final a = doc.data();
      final status = (a['status'] as String? ?? 'pending').toLowerCase();
      final received = a['created_at'];
      return status == 'pending' ||
          isInSelectedPeriod(_parseDocApptDate(a)) ||
          (received is Timestamp && isInSelectedPeriod(received.toDate()));
    }).toList();

    int totalApts = periodRequests.length;
    int confirmedCount = 0;
    int pendingCount = 0;
    int rescheduledCount = 0;
    int refusedCount = 0;

    int cabCount = 0;
    int cabTotal = 0;
    int teleCount = 0;
    int teleTotal = 0;
    int domCount = 0;
    int domTotal = 0;

    for (final doc in periodRequests) {
      final status = (doc.data()['status'] as String? ?? 'pending').toLowerCase();
      if (status == 'confirmed' || status == 'completed') {
        confirmedCount++;
      } else if (status == 'rescheduled') {
        rescheduledCount++;
      } else if (status == 'refused' || status == 'cancelled') {
        refusedCount++;
      } else {
        pendingCount++;
      }
    }

    for (final doc in periodApts) {
      final a = doc.data();
      final status = (a['status'] as String? ?? 'pending').toLowerCase();

      // Revenus : uniquement les consultations terminées, au montant réellement encaissé.
      if (status == 'completed') {
        final mode = (a['consult_mode'] as String? ?? '').toLowerCase();
        final paid = _paidOf(a);
        if (mode.contains('tele') || mode.contains('visio')) {
          teleCount++;
          teleTotal += paid;
        } else if (mode.contains('domicile')) {
          domCount++;
          domTotal += paid;
        } else {
          cabCount++;
          cabTotal += paid;
        }
      }
    }

    final int totalRevenue = cabTotal + teleTotal + domTotal;
    final int totalPaidCount = cabCount + teleCount + domCount;

    // Filtrer les ordonnances
    final periodPrescs = doctorPrescs.where((doc) {
      final p = doc.data();
      DateTime? pDate;
      final st = p['signature_timestamp'];
      if (st is Timestamp) pDate = st.toDate();
      final ca = p['created_at'];
      if (pDate == null && ca is Timestamp) pDate = ca.toDate();
      return isInSelectedPeriod(pDate);
    }).toList();

    int totalPrescriptions = periodPrescs.length;
    int strictPrescriptions = 0;
    int genericPrescriptions = 0;
    for (final p in periodPrescs) {
      final isMandatory = p.data()['is_mandatory'] == true;
      if (isMandatory) {
        strictPrescriptions++;
      } else {
        genericPrescriptions++;
      }
    }

    final int decidedApts = confirmedCount + refusedCount;
    final double acceptanceRate = decidedApts > 0 ? (confirmedCount / decidedApts) * 100 : 0.0;

    // Calcul des données pour la courbe (LineChart)
    List<String> xLabels = [];
    List<double> yValues = [];
    final bool isRevenueMetric = _chartMetric == 'revenus';

    if (_revenuePeriod == 'jour') {
      xLabels = ['8h', '10h', '12h', '14h', '16h', '18h'];
      yValues = List.filled(6, 0.0);
      for (final doc in periodApts) {
        final a = doc.data();
        final status = (a['status'] as String? ?? '').toLowerCase();
        if (isRevenueMetric && status != 'completed') continue;
        final d = _parseDocApptDate(a);
        final hour = d?.hour ?? 8;
        int slotIdx = ((hour - 8) / 2).floor().clamp(0, 5);
        int val = 1;
        if (isRevenueMetric) {
          final mode = (a['consult_mode'] as String? ?? '').toLowerCase();
          val = _paidOf(a);
        }
        yValues[slotIdx] += val.toDouble();
      }
    } else if (_revenuePeriod == 'semaine') {
      xLabels = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
      yValues = List.filled(7, 0.0);
      for (final doc in periodApts) {
        final a = doc.data();
        final status = (a['status'] as String? ?? '').toLowerCase();
        if (isRevenueMetric && status != 'completed') continue;
        final d = _parseDocApptDate(a);
        if (d != null) {
          int dayIdx = (d.weekday - 1).clamp(0, 6);
          int val = 1;
          if (isRevenueMetric) {
            final mode = (a['consult_mode'] as String? ?? '').toLowerCase();
            val = _paidOf(a);
          }
          yValues[dayIdx] += val.toDouble();
        }
      }
    } else if (_revenuePeriod == 'mois') {
      xLabels = ['Sem 1', 'Sem 2', 'Sem 3', 'Sem 4'];
      yValues = List.filled(4, 0.0);
      for (final doc in periodApts) {
        final a = doc.data();
        final status = (a['status'] as String? ?? '').toLowerCase();
        if (isRevenueMetric && status != 'completed') continue;
        final d = _parseDocApptDate(a);
        if (d != null) {
          int weekIdx = ((d.day - 1) / 7).floor().clamp(0, 3);
          int val = 1;
          if (isRevenueMetric) {
            final mode = (a['consult_mode'] as String? ?? '').toLowerCase();
            val = _paidOf(a);
          }
          yValues[weekIdx] += val.toDouble();
        }
      }
    } else {
      xLabels = ['Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin', 'Juil', 'Aoû', 'Sep', 'Oct', 'Nov', 'Déc'];
      yValues = List.filled(12, 0.0);
      for (final doc in periodApts) {
        final a = doc.data();
        final status = (a['status'] as String? ?? '').toLowerCase();
        if (isRevenueMetric && status != 'completed') continue;
        final d = _parseDocApptDate(a);
        if (d != null) {
          int monthIdx = (d.month - 1).clamp(0, 11);
          int val = 1;
          if (isRevenueMetric) {
            final mode = (a['consult_mode'] as String? ?? '').toLowerCase();
            val = _paidOf(a);
          }
          yValues[monthIdx] += val.toDouble();
        }
      }
    }

    final double maxVal = yValues.isNotEmpty ? yValues.reduce(math.max) : 0.0;
    final double maxY = maxVal > 0 ? (maxVal * 1.3) : (isRevenueMetric ? 50000.0 : 8.0);
    final double gridInterval = maxY > 0 ? (maxY / 4) : 10.0;

    final List<FlSpot> spots = [];
    for (int i = 0; i < yValues.length; i++) {
      spots.add(FlSpot(i.toDouble(), yValues[i]));
    }

    final formatter = NumberFormat('#,###', 'fr_FR');
    final formattedTotal = formatter.format(totalRevenue).replaceAll('\u00A0', ' ');

    String periodTitle;
    if (_revenuePeriod == 'jour') {
      periodTitle = 'Aujourd\'hui';
    } else if (_revenuePeriod == 'semaine') {
      periodTitle = 'Cette semaine';
    } else if (_revenuePeriod == 'mois') {
      periodTitle = 'Ce mois';
    } else {
      periodTitle = 'Cette année';
    }

    // Pourcentages de répartition
    final int safeTotalPaid = totalPaidCount > 0 ? totalPaidCount : 1;
    final int cabPct = ((cabCount / safeTotalPaid) * 100).round();
    final int telePct = ((teleCount / safeTotalPaid) * 100).round();
    final int domPct = ((domCount / safeTotalPaid) * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── 1. EN-TÊTE DU DASHBOARD & FILTRE DE PÉRIODE ──
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F8A7E).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.insights_rounded, color: Color(0xFF0F8A7E), size: 18),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    AppI18n.instance.t('doc_dash_title'),
                    style: GoogleFonts.outfit(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0D2B1F),
                    ),
                  ),
                ],
              ),
              // Boutons Sélecteur de période (Jour, Semaine, Mois, Année)
              Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F3),
                  borderRadius: BorderRadius.circular(20.0),
                ),
                child: Row(
                  children: [
                    _buildPeriodFilterTab('jour', AppI18n.instance.t('doc_period_day')),
                    _buildPeriodFilterTab('semaine', AppI18n.instance.t('doc_period_week')),
                    _buildPeriodFilterTab('mois', AppI18n.instance.t('doc_period_month')),
                    _buildPeriodFilterTab('annee', AppI18n.instance.t('doc_period_year')),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ── 2. CARTE HERO : REVENUS GAGNÉS ──
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F8A7E), Color(0xFF139687), Color(0xFF00C896)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F8A7E).withValues(alpha: 0.28),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.account_balance_wallet_rounded, color: Colors.white70, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          '${AppI18n.instance.t('doc_total_revenue')} • ${periodTitle.toUpperCase()}',
                          style: GoogleFonts.outfit(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white70,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$totalPaidCount ${totalPaidCount > 1 ? AppI18n.instance.t('doc_consult_plural') : AppI18n.instance.t('doc_consult_singular')}',
                        style: GoogleFonts.outfit(fontSize: 11.5, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '$formattedTotal FCFA',
                  style: GoogleFonts.outfit(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 14),
                // 3 sous-badges de revenus
                Row(
                  children: [
                    _buildRevenueSubBadge(AppI18n.instance.t('doc_cabinet'), '$cabTotal F', '$cabCount', const Color(0xFF00A884)),
                    const SizedBox(width: 8),
                    _buildRevenueSubBadge(AppI18n.instance.t('doc_teleconsult_short'), '$teleTotal F', '$teleCount', const Color(0xFF80D8FF)),
                    const SizedBox(width: 8),
                    _buildRevenueSubBadge(AppI18n.instance.t('doc_stat_home'), '$domTotal F', '$domCount', const Color(0xFFFFD180)),
                  ],
                ),
              ],
            ),
          ),
        ),

        // ── 3. GRILLE DE KPIs D'ACTIVITÉ (4 Cartes) ──
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
          child: Column(
            children: [
              Row(
                children: [
                  _buildKpiCard(
                    title: AppI18n.instance.t('doc_kpi_requests'),
                    value: '$totalApts',
                    subtitle: AppI18n.instance.t('doc_kpi_period_total'),
                    icon: Icons.event_note_rounded,
                    color: const Color(0xFF007560),
                  ),
                  const SizedBox(width: 10),
                  _buildKpiCard(
                    title: AppI18n.instance.t('doc_kpi_accepted'),
                    value: '$confirmedCount',
                    subtitle: '${acceptanceRate.toStringAsFixed(0)}% ${AppI18n.instance.t('doc_kpi_of_total')}',
                    icon: Icons.check_circle_rounded,
                    color: const Color(0xFF00A884),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildKpiCard(
                    title: AppI18n.instance.t('doc_kpi_pending'),
                    value: '$pendingCount',
                    subtitle: '${AppI18n.instance.t('doc_kpi_to_handle')} ($rescheduledCount ${AppI18n.instance.t('doc_kpi_rescheduled_word')})',
                    icon: Icons.schedule_rounded,
                    color: const Color(0xFFE67E22),
                  ),
                  const SizedBox(width: 10),
                  _buildKpiCard(
                    title: AppI18n.instance.t('doc_kpi_refused'),
                    value: '$refusedCount',
                    subtitle: AppI18n.instance.t('doc_kpi_refused_sub'),
                    icon: Icons.cancel_rounded,
                    color: const Color(0xFFE53935),
                  ),
                ],
              ),
            ],
          ),
        ),

        // ── 4. CARTE ORDONNANCES MÉDICALES DÉLIVRÉES ──
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE5ECE8)),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 3)),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F8A7E).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.medication_rounded, color: Color(0xFF0F8A7E), size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppI18n.instance.t('doc_rx_issued'),
                        style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF0D2B1F)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$totalPrescriptions ($periodTitle)',
                        style: GoogleFonts.outfit(fontSize: 11.5, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F8A7E).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$strictPrescriptions ${AppI18n.instance.t('doc_rx_strict')}',
                        style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFF0F8A7E)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$genericPrescriptions ${AppI18n.instance.t('doc_rx_equiv')}',
                      style: GoogleFonts.outfit(fontSize: 10.5, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // ── 5. COURBE D'ACTIVITÉ & TENDANCES (fl_chart LineChart) ──
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE5ECE8)),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.show_chart_rounded, color: Color(0xFF0F8A7E), size: 18),
                            const SizedBox(width: 6),
                            Text(
                              'Courbe d\'Activité',
                              style: GoogleFonts.outfit(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF0D2B1F),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          isRevenueMetric ? 'Évolution des revenus ($periodTitle)' : 'Évolution des RDV ($periodTitle)',
                          style: GoogleFonts.outfit(fontSize: 11.5, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                    // Toggle Métrique : FCFA vs RDV
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F3),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          InkWell(
                            onTap: () => setState(() => _chartMetric = 'revenus'),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: isRevenueMetric ? const Color(0xFF0F8A7E) : Colors.transparent,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                'FCFA',
                                style: GoogleFonts.outfit(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: isRevenueMetric ? Colors.white : Colors.grey[700],
                                ),
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () => setState(() => _chartMetric = 'rdv'),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: !isRevenueMetric ? const Color(0xFF0F8A7E) : Colors.transparent,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                'RDV',
                                style: GoogleFonts.outfit(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: !isRevenueMetric ? Colors.white : Colors.grey[700],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 180,
                  child: LineChart(
                    LineChartData(
                      lineTouchData: LineTouchData(
                        enabled: true,
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipColor: (touchedSpot) => const Color(0xFF0D2B1F),
                          getTooltipItems: (touchedSpots) {
                            return touchedSpots.map((spot) {
                              final valStr = isRevenueMetric
                                  ? '${NumberFormat('#,###', 'fr_FR').format(spot.y.toInt())} F'
                                  : '${spot.y.toInt()} RDV';
                              return LineTooltipItem(
                                valStr,
                                GoogleFonts.outfit(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              );
                            }).toList();
                          },
                        ),
                      ),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: gridInterval > 0 ? gridInterval : 10,
                        getDrawingHorizontalLine: (value) => FlLine(
                          color: Colors.grey.withValues(alpha: 0.15),
                          strokeWidth: 1,
                        ),
                      ),
                      titlesData: FlTitlesData(
                        show: true,
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            interval: 1,
                            getTitlesWidget: (value, meta) {
                              final idx = value.toInt();
                              if (idx >= 0 && idx < xLabels.length) {
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Text(
                                    xLabels[idx],
                                    style: GoogleFonts.outfit(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                );
                              }
                              return const SizedBox();
                            },
                          ),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      minX: 0,
                      maxX: (xLabels.length - 1).toDouble(),
                      minY: 0,
                      maxY: maxY,
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: true,
                          curveSmoothness: 0.35,
                          color: const Color(0xFF0F8A7E),
                          barWidth: 3.5,
                          isStrokeCapRound: true,
                          dotData: FlDotData(
                            show: true,
                            getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                              radius: 4,
                              color: const Color(0xFF0F8A7E),
                              strokeWidth: 2,
                              strokeColor: Colors.white,
                            ),
                          ),
                          belowBarData: BarAreaData(
                            show: true,
                            gradient: LinearGradient(
                              colors: [
                                const Color(0xFF0F8A7E).withValues(alpha: 0.28),
                                const Color(0xFF0F8A7E).withValues(alpha: 0.0),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // ── 6. RÉPARTITION DES MODES DE CONSULTATION ──
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE5ECE8)),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Répartition des Modes de Consultation',
                  style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF0D2B1F)),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    height: 12,
                    child: Row(
                      children: [
                        Expanded(flex: math.max(1, cabCount), child: Container(color: const Color(0xFF00A884))),
                        Expanded(flex: math.max(1, teleCount), child: Container(color: const Color(0xFF0F8A7E))),
                        Expanded(flex: math.max(1, domCount), child: Container(color: const Color(0xFFE67E22))),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildModeLegendDot('Cabinet', '$cabCount ($cabPct%)', const Color(0xFF00A884)),
                    _buildModeLegendDot('Téléconsult.', '$teleCount ($telePct%)', const Color(0xFF0F8A7E)),
                    _buildModeLegendDot('À Domicile', '$domCount ($domPct%)', const Color(0xFFE67E22)),
                  ],
                ),
              ],
            ),
          ),
        ),

        // ── 7. TAUX D'ACCEPTATION & PERFORMANCE ──
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F8F5),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFD4EAE0)),
            ),
            child: Row(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: CircularProgressIndicator(
                        value: (acceptanceRate / 100).clamp(0.0, 1.0),
                        backgroundColor: Colors.grey.withValues(alpha: 0.2),
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF00A884)),
                        strokeWidth: 4.5,
                      ),
                    ),
                    Text(
                      '${acceptanceRate.toStringAsFixed(0)}%',
                      style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFF00A884)),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Taux d\'acceptation des demandes',
                        style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.bold, color: const Color(0xFF0D2B1F)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$confirmedCount consultations acceptées sur $totalApts demandes.',
                        style: GoogleFonts.outfit(fontSize: 11, color: Colors.grey[700]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPeriodFilterTab(String periodKey, String label) {
    final isSelected = _revenuePeriod == periodKey;
    return InkWell(
      onTap: () => setState(() => _revenuePeriod = periodKey),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0F8A7E) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF0F8A7E).withValues(alpha: 0.2),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 11.5,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : Colors.grey[700],
          ),
        ),
      ),
    );
  }

  Widget _buildRevenueSubBadge(String label, String amount, String count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              amount,
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            Text(
              count,
              style: GoogleFonts.outfit(
                fontSize: 9.5,
                color: Colors.white60,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return card3DExpanded(Expanded(
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE5ECE8)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.outfit(fontSize: 11, color: Colors.grey[600], fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    value,
                    style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF0D2B1F)),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.outfit(fontSize: 10, color: color, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ));
  }

  Widget _buildModeLegendDot(String label, String value, Color color) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          '$label: ',
          style: GoogleFonts.outfit(fontSize: 11, color: Colors.grey[600]),
        ),
        Text(
          value,
          style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFF0D2B1F)),
        ),
      ],
    );
  }
  Future<void> _showAddDoctorPrestationDialog(
      BuildContext context, Map<String, dynamic>? doctorData) async {
    final titleCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final durationCtrl = TextEditingController(text: '30 min');
    final descCtrl = TextEditingController();
    String prestationType = _doctorServiceTab == 'examens' ? 'examen' : 'service';

    await showDialog3D(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Color(0xFFE8F7F2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.post_add_rounded,
                    color: Color(0xFF0F8A7E), size: 22),
              ),
              const SizedBox(width: 10),
              Text(
                'Nouvelle Prestation',
                style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: Text('🩺 Service / Soin',
                            style: GoogleFonts.outfit(
                                fontWeight: FontWeight.w600, fontSize: 12)),
                        selected: prestationType == 'service',
                        selectedColor: const Color(0xFFE8F7F2),
                        onSelected: (val) {
                          if (val) setDialogState(() => prestationType = 'service');
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: Text('🔬 Examen',
                            style: GoogleFonts.outfit(
                                fontWeight: FontWeight.w600, fontSize: 12)),
                        selected: prestationType == 'examen',
                        selectedColor: const Color(0xFFE8F7F2),
                        onSelected: (val) {
                          if (val) setDialogState(() => prestationType = 'examen');
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Field3D(child: TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: prestationType == 'service'
                        ? 'Nom du service / soin *'
                        : 'Nom de l\'examen *',
                    hintText: prestationType == 'service'
                        ? 'ex: Consultation générale, Pansement'
                        : 'ex: ECG, Échographie, Bilan sanguin',
                    prefixIcon: Icon(prestationType == 'service'
                        ? Icons.medical_services_outlined
                        : Icons.biotech_rounded),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                )),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Field3D(child: TextField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Tarif (FCFA) *',
                          hintText: '15000',
                          prefixIcon: const Icon(Icons.payments_outlined),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      )),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Field3D(child: TextField(
                        controller: durationCtrl,
                        decoration: InputDecoration(
                          labelText: 'Durée',
                          hintText: '30 min',
                          prefixIcon: const Icon(Icons.timer_outlined),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      )),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Field3D(child: TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Description (optionnel)',
                    hintText: 'Précisions, préparation requise...',
                    prefixIcon: const Icon(Icons.notes_rounded),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                )),
              ],
            ),
          ),
          actions: [
            TextButton3D(
              onPressed: () => Navigator.pop(ctx),
              child:
                  Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey)),
            ),
            ElevatedButton3D(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F8A7E),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              ),
              onPressed: () async {
                final title = titleCtrl.text.trim();
                final rawPrice = priceCtrl.text.trim();
                if (title.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text(
                            'Veuillez renseigner le nom de la prestation.')),
                  );
                  return;
                }
                final formattedPrice = rawPrice.isNotEmpty
                    ? (rawPrice.contains('FCFA') ? rawPrice : '$rawPrice FCFA')
                    : 'Sur devis';

                final docUid = currentUserUid.isNotEmpty
                    ? currentUserUid
                    : (doctorData?['id'] ?? '').toString();
                final docName = currentUserDisplayName.isNotEmpty
                    ? currentUserDisplayName
                    : (doctorData?['display_name'] ??
                            doctorData?['name'] ??
                            'Médecin')
                        .toString();
                final clinicId = (doctorData?['clinic_uid'] ??
                        doctorData?['clinic_id'] ??
                        doctorData?['clinicId'] ??
                        '')
                    .toString();
                final clinicName = (doctorData?['clinic_name'] ?? '').toString();

                final prestationData = {
                  'title': title,
                  'type': prestationType,
                  'price': formattedPrice,
                  'duration': durationCtrl.text.trim().isNotEmpty
                      ? durationCtrl.text.trim()
                      : '30 min',
                  'desc': descCtrl.text.trim(),
                  'doctor_id': docUid,
                  'doctor_name': docName,
                  'clinic_uid': clinicId,
                  'clinic_name': clinicName,
                  'created_at': FieldValue.serverTimestamp(),
                };

                await FirebaseFirestore.instance
                    .collection('prestations')
                    .add(prestationData);

                if (clinicId.isNotEmpty) {
                  await FirebaseFirestore.instance
                      .collection('clinics')
                      .doc(clinicId)
                      .collection('prestations')
                      .add(prestationData);
                }

                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text('$title enregistré avec succès ✓'),
                    backgroundColor: const Color(0xFF00A884),
                  ));
                }
              },
              child: Text('Enregistrer',
                  style: GoogleFonts.outfit(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditDoctorPrestationDialog(
      BuildContext context, Map<String, dynamic> item) async {
    final titleCtrl = TextEditingController(
        text: (item['title'] ?? item['name'] ?? '').toString());
    final rawP =
        (item['price'] ?? '').toString().replaceAll('FCFA', '').trim();
    final priceCtrl =
        TextEditingController(text: rawP == 'Sur devis' ? '' : rawP);
    final durationCtrl =
        TextEditingController(text: (item['duration'] ?? '30 min').toString());
    final descCtrl = TextEditingController(
        text: (item['desc'] ?? item['description'] ?? '').toString());
    String prestationType =
        (item['type'] ?? 'service').toString().toLowerCase();
    if (prestationType != 'examen' && prestationType != 'service') {
      prestationType = 'service';
    }

    final docId = (item['id'] ?? '').toString();

    await showDialog3D(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Color(0xFFE8F7F2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.edit_note_rounded,
                    color: Color(0xFF0F8A7E), size: 22),
              ),
              const SizedBox(width: 10),
              Text(
                'Modifier Prestation',
                style: GoogleFonts.outfit(
                    fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: Text('🩺 Service',
                            style: GoogleFonts.outfit(
                                fontWeight: FontWeight.w600, fontSize: 12)),
                        selected: prestationType == 'service',
                        selectedColor: const Color(0xFFE8F7F2),
                        onSelected: (val) {
                          if (val) setDialogState(() => prestationType = 'service');
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: Text('🔬 Examen',
                            style: GoogleFonts.outfit(
                                fontWeight: FontWeight.w600, fontSize: 12)),
                        selected: prestationType == 'examen',
                        selectedColor: const Color(0xFFE8F7F2),
                        onSelected: (val) {
                          if (val) setDialogState(() => prestationType = 'examen');
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Field3D(child: TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: 'Nom *',
                    prefixIcon: Icon(prestationType == 'service'
                        ? Icons.medical_services_outlined
                        : Icons.biotech_rounded),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                )),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Field3D(child: TextField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Tarif (FCFA)',
                          prefixIcon: const Icon(Icons.payments_outlined),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      )),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Field3D(child: TextField(
                        controller: durationCtrl,
                        decoration: InputDecoration(
                          labelText: 'Durée',
                          prefixIcon: const Icon(Icons.timer_outlined),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      )),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Field3D(child: TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Description',
                    prefixIcon: const Icon(Icons.notes_rounded),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                )),
              ],
            ),
          ),
          actions: [
            TextButton3D(
              onPressed: () => Navigator.pop(ctx),
              child:
                  Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey)),
            ),
            ElevatedButton3D(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F8A7E),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              ),
              onPressed: () async {
                final title = titleCtrl.text.trim();
                final rawPrice = priceCtrl.text.trim();
                if (title.isEmpty) return;

                final formattedPrice = rawPrice.isNotEmpty
                    ? (rawPrice.contains('FCFA') ? rawPrice : '$rawPrice FCFA')
                    : 'Sur devis';

                if (docId.isNotEmpty) {
                  await FirebaseFirestore.instance
                      .collection('prestations')
                      .doc(docId)
                      .update({
                    'title': title,
                    'type': prestationType,
                    'price': formattedPrice,
                    'duration': durationCtrl.text.trim(),
                    'desc': descCtrl.text.trim(),
                    'updated_at': FieldValue.serverTimestamp(),
                  });
                }

                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text('$title modifié ✓'),
                    backgroundColor: const Color(0xFF00A884),
                  ));
                }
              },
              child: Text('Enregistrer',
                  style: GoogleFonts.outfit(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteDoctorPrestation(
      BuildContext context, String docId, String title) async {
    final confirm = await showDialog3D<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text3D(child: Text('Supprimer $title ?',
            style: GoogleFonts.outfit(fontWeight: FontWeight.bold))),
        content: const Text(
            'Cette prestation ne sera plus visible par les patients.'),
        actions: [
          TextButton3D(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey)),
          ),
          ElevatedButton3D(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Supprimer',
                style: GoogleFonts.outfit(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true && docId.isNotEmpty) {
      await FirebaseFirestore.instance
          .collection('prestations')
          .doc(docId)
          .delete();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('$title supprimé.'),
          backgroundColor: Colors.red.shade700,
        ));
      }
    }
  }

  Widget _buildDoctorServicesExamsSection(Map<String, dynamic>? data) {
    final clinicId = (data?['clinic_uid'] ??
            data?['clinic_id'] ??
            data?['clinicId'] ??
            '')
        .toString();
    final docUid = currentUserUid;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('prestations').snapshots(),
      builder: (context, snapshot) {
        final List<Map<String, dynamic>> prestations = [];
        if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
          for (final doc in snapshot.data!.docs) {
            final pData = doc.data();
            final pDocId = (pData['doctor_id'] ??
                    pData['doctorId'] ??
                    pData['practitioner_id'] ??
                    '')
                .toString();
            final pClinicId = (pData['clinic_uid'] ??
                    pData['clinic_id'] ??
                    pData['clinicId'] ??
                    '')
                .toString();

            bool matches = false;
            if (docUid.isNotEmpty && pDocId == docUid) {
              matches = true;
            } else if (clinicId.isNotEmpty &&
                pClinicId == clinicId &&
                (pDocId.isEmpty || pDocId == 'all' || pDocId == docUid)) {
              matches = true;
            }

            if (matches) {
              prestations.add({
                'id': doc.id,
                ...pData,
              });
            }
          }
        }

        final isServices = _doctorServiceTab == 'services';
        final services = prestations.where((p) {
          final t = (p['type'] ?? 'service').toString().toLowerCase();
          return t == 'service' || t == 'consultation' || !t.contains('exam');
        }).toList();

        final examens = prestations.where((p) {
          final t = (p['type'] ?? '').toString().toLowerCase();
          return t == 'examen' || t == 'exam' || t.contains('exam');
        }).toList();

        final currentList = isServices ? services : examens;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: const Color(0xFFE5ECE8), width: 1.0),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F7F2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.medical_services_rounded,
                            color: Color(0xFF0F8A7E),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Services & Examens',
                          style: GoogleFonts.outfit(
                            fontSize: 15.0,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0D2B1F),
                          ),
                        ),
                      ],
                    ),
                                        InkWell(
                      onTap: () => _showAddDoctorPrestationDialog(context, data),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F8A7E).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.add_rounded, size: 16, color: Color(0xFF0F8A7E)),
                            const SizedBox(width: 4),
                            Text(
                              'Ajouter',
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF0F8A7E),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(3.0),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F3),
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () =>
                              setState(() => _doctorServiceTab = 'services'),
                          borderRadius: BorderRadius.circular(9.0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            decoration: BoxDecoration(
                              color:
                                  isServices ? Colors.white : Colors.transparent,
                              borderRadius: BorderRadius.circular(9.0),
                              boxShadow: isServices
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.08),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Center(
                              child: Text(
                                '🩺 Services (${services.length})',
                                style: GoogleFonts.outfit(
                                  fontSize: 12.5,
                                  fontWeight: isServices
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: isServices
                                      ? const Color(0xFF0F8A7E)
                                      : Colors.grey[700],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: () =>
                              setState(() => _doctorServiceTab = 'examens'),
                          borderRadius: BorderRadius.circular(9.0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            decoration: BoxDecoration(
                              color: !isServices
                                  ? Colors.white
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(9.0),
                              boxShadow: !isServices
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.08),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Center(
                              child: Text(
                                '🔬 Examens (${examens.length})',
                                style: GoogleFonts.outfit(
                                  fontSize: 12.5,
                                  fontWeight: !isServices
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: !isServices
                                      ? const Color(0xFF0F8A7E)
                                      : Colors.grey[700],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (currentList.isEmpty)
                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FBFA),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE8F0EC)),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          isServices
                              ? Icons.medical_services_outlined
                              : Icons.biotech_outlined,
                          size: 32,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isServices
                              ? 'Aucun service renseigné par la clinique'
                              : 'Aucun examen renseigné par la clinique',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF0D2B1F),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Les prestations ajoutées par votre clinique ou par vous-même apparaîtront ici automatiquement.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            fontSize: 11.5,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton3D.icon(
                          icon: const Icon(Icons.add_rounded, size: 16, color: Colors.white),
                          label: Text(
                            isServices ? 'Ajouter un service' : 'Ajouter un examen',
                            style: GoogleFonts.outfit(
                                fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0F8A7E),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: () => _showAddDoctorPrestationDialog(context, data),
                        ),
                      ],
                    ),
                  )
                else
                  ...currentList.map((item) {
                    final title =
                        (item['title'] ?? item['name'] ?? 'Prestation')
                            .toString();
                    final desc =
                        (item['desc'] ?? item['description'] ?? '').toString();
                    final price = (item['price'] ?? 'Sur devis').toString();
                    final color = isServices
                        ? const Color(0xFF00A884)
                        : const Color(0xFF0F8A7E);
                    final iconData = isServices
                        ? Icons.medical_services_rounded
                        : Icons.biotech_rounded;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFBFDFD),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE8F0EC)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(iconData, color: color, size: 20),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: GoogleFonts.outfit(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF0D2B1F),
                                  ),
                                ),
                                if (desc.isNotEmpty)
                                  Text(
                                    desc,
                                    style: GoogleFonts.outfit(
                                      fontSize: 11,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                price.contains('FCFA')
                                    ? price
                                    : '$price FCFA',
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF00A884),
                                ),
                              ),
                              Container(
                                margin: const EdgeInsets.only(top: 2),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE8F7F2),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Actif',
                                  style: GoogleFonts.outfit(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF0F8A7E),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 8),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InkWell(
                                onTap: () => _showEditDoctorPrestationDialog(context, item),
                                child: const Padding(
                                  padding: EdgeInsets.all(4.0),
                                  child: Icon(Icons.edit_outlined, size: 17, color: Color(0xFF0F8A7E)),
                                ),
                              ),
                              const SizedBox(width: 4),
                              InkWell(
                                onTap: () => _deleteDoctorPrestation(
                                    context, (item['id'] ?? '').toString(), title),
                                child: Padding(
                                  padding: const EdgeInsets.all(4.0),
                                  child: Icon(Icons.delete_outline_rounded, size: 17, color: Colors.red.shade400),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        );
      },
    );
  }
}





