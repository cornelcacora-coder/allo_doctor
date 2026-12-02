import '/auth/firebase_auth/auth_util.dart';
import '/auth/role_guard.dart';
import '/components/log_out_widget.dart';
import '/components/nav_bar_clinic_widget.dart';
import '/components/notification_bell_widget.dart';
import '/components/theme_toggle_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'dart:math' as math;
import 'dart:ui';
import '/index.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '/backend/establishment_service.dart';
import '/clinique/clinic_beds_page.dart';
import '/clinique/clinic_blood_bank_page.dart';
import '/clinique/clinic_team_page.dart';
import '/clinique/service_workspace_page.dart';
import '/components/admission_dialog_helper.dart';
import 'home_clinique_model.dart';
export 'home_clinique_model.dart';

class HomeCliniqueWidget extends StatefulWidget {
  const HomeCliniqueWidget({super.key});

  static String routeName = 'HomeClinique';
  static String routePath = '/homeClinique';

  @override
  State<HomeCliniqueWidget> createState() => _HomeCliniqueWidgetState();
}

class _HomeCliniqueWidgetState extends State<HomeCliniqueWidget> {
  late HomeCliniqueModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  String _selectedPeriod = 'semaine'; // 'jour', 'semaine', 'mois', 'annee'
  String _chartMetric = 'rdv'; // 'rdv', 'patients', 'analyses'

  Stream<QuerySnapshot<Map<String, dynamic>>>? _appointmentsStream;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _labOrdersStream;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _episodesStream;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _bedsStream;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _staffStream;

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => HomeCliniqueModel());

    _model.textController ??= TextEditingController();
    _model.textFieldFocusNode ??= FocusNode();

    if (currentUserUid.isNotEmpty) {
      _appointmentsStream =
          FirebaseFirestore.instance.collection('appointments').snapshots();
      _labOrdersStream =
          FirebaseFirestore.instance.collection('lab_orders').snapshots();
      _episodesStream = FirebaseFirestore.instance
          .collection('care_episodes')
          .where('clinic_id', isEqualTo: currentUserUid)
          .snapshots();
      _bedsStream = FirebaseFirestore.instance
          .collection('clinics')
          .doc(currentUserUid)
          .collection('beds')
          .snapshots();
      _staffStream = FirebaseFirestore.instance
          .collection('clinics')
          .doc(currentUserUid)
          .collection('staff')
          .snapshots();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      safeSetState(() {});
      await guardRole(context, 'clinique');
      // Initialise les services de base si l'établissement débute
      if (currentUserUid.isNotEmpty) {
        await EstablishmentService.seedDefaultServicesIfEmpty(currentUserUid);
      }
      // Synchronise le doc clinics/{uid} pour la liste patient.
      _syncClinicDocument();
    });
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  /// Crée ou met à jour le document clinics/{uid} dans Firestore
  /// afin que la clinique apparaisse dans la liste patient.
  Future<void> _syncClinicDocument() async {
    final uid = currentUserUid;
    if (uid.isEmpty) return;
    try {
      final userSnap = await FirebaseFirestore.instance
          .collection('users').doc(uid).get();
      final userData = userSnap.data() ?? {};
      final practSnap = await FirebaseFirestore.instance
          .collection('practitioners').doc(uid).get();
      final practData = practSnap.data() ?? {};

      final name = ((userData['display_name'] as String?) ??
          (userData['displayName'] as String?) ??
          (userData['name'] as String?) ??
          (practData['name'] as String?) ??
          currentUserDisplayName).trim();
      final address = ((practData['address'] as String?) ??
          (userData['address'] as String?) ?? '').trim();
      final city = ((practData['city'] as String?) ??
          (userData['city'] as String?) ?? 'Brazzaville').trim();
      final phone = ((practData['phone_number'] as String?) ??
          (userData['phone_number'] as String?) ?? '').trim();
      final photoUrl = ((practData['photo_url'] as String?) ??
          (userData['photo_url'] as String?) ?? '').trim();
      final rawServices = practData['services'] ?? userData['services'] ?? practData['specialty'] ?? userData['specialty'];
      final List<dynamic> services = rawServices is List
          ? rawServices
          : (rawServices is String && rawServices.trim().isNotEmpty
              ? [rawServices.trim()]
              : []);

      await FirebaseFirestore.instance
          .collection('clinics').doc(uid).set({
        'name': name.isNotEmpty ? name : 'Clinique',
        'address': address,
        'city': city,
        'phone_number': phone,
        'photo_url': photoUrl,
        'services': services,
        'uid': uid,
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('_syncClinicDocument error: $e');
    }
  }


  /// Boîte de dialogue pour inviter un collaborateur dans un service
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: const Color(0xFFF7F9FA),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0F766E),
          automaticallyImplyLeading: false,
          elevation: 2.0,
          title: Row(
            mainAxisSize: MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ─── LOGO OFFICIEL DE L'APPLICATION + NOM ───
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44.0,
                    height: 44.0,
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
                      borderRadius: BorderRadius.circular(22.0),
                      child: Image.asset(
                        'assets/images/Logo_Mini-removebg-preview.png',
                        width: 36.0,
                        height: 36.0,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12.0),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Allô Docteur',
                        style: GoogleFonts.outfit(
                          fontSize: 19.0,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 0.3,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 1.0),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.25),
                          borderRadius: BorderRadius.circular(4.0),
                        ),
                        child: Text(
                          'ESPACE CLINIQUE',
                          style: GoogleFonts.outfit(
                            fontSize: 10.0,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // ─── BOUTONS ACTIONS (PARAMÈTRES & DÉCONNEXION) ───
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox.shrink(),
                  const SizedBox(width: 8.0),
                  Container(
                    width: 38.0,
                    height: 38.0,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                    alignment: Alignment.center,
                    child: const NotificationBellWidget(iconColor: Colors.white, size: 21.0),
                  ),
                  const SizedBox(width: 8.0),
                  InkWell(
                    onTap: () async {
                      await showModalBottomSheet(
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        enableDrag: false,
                        context: context,
                        builder: (context) {
                          return Padding(
                            padding: MediaQuery.viewInsetsOf(context),
                            child: LogOutWidget(),
                          );
                        },
                      );
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 38.0,
                      height: 38.0,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                      child: const Icon(Icons.logout_rounded, color: Colors.white, size: 21.0),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        body: Stack(
          alignment: AlignmentDirectional.topCenter,
          children: [
            SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.max,
                children: [
                  // ─── HERO BANNER CLINIQUE (Design Médical Moderne) ───
                  StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                    stream: currentUserUid.isNotEmpty
                        ? FirebaseFirestore.instance.collection('users').doc(currentUserUid).snapshots()
                        : null,
                    builder: (context, userSnapshot) {
                      return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                        stream: currentUserUid.isNotEmpty
                            ? FirebaseFirestore.instance.collection('practitioners').doc(currentUserUid).snapshots()
                            : null,
                        builder: (context, practSnapshot) {
                          final userData = userSnapshot.data?.data();
                          final practData = practSnapshot.data?.data();

                          final userStatus = ((userData?['status'] as String?) ?? '').toLowerCase().trim();
                          final practStatus = ((practData?['status'] as String?) ?? '').toLowerCase().trim();

                          final isValidated = userStatus == 'validé' ||
                              userStatus == 'valide' ||
                              userStatus == 'active' ||
                              userData?['isValidated'] == true ||
                              userData?['is_validated'] == true ||
                              practStatus == 'validé' ||
                              practStatus == 'valide' ||
                              practStatus == 'active' ||
                              practData?['isValidated'] == true ||
                              practData?['is_validated'] == true;

                          final rawName = (practData?['name'] as String?) ??
                              (userData?['displayName'] as String?) ??
                              (userData?['name'] as String?) ??
                              (currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Clinique Partenaire');
                          final displayName = rawName.trim().isNotEmpty ? rawName.trim() : 'Clinique Partenaire';

                          final photoUrl = (practData?['photo_url'] as String?) ??
                              (userData?['photoUrl'] as String?) ??
                              (userData?['photo_url'] as String?) ??
                              currentUserPhoto;
                          final city = ((practData?['city'] as String?) ??
                                  (userData?['city'] as String?) ??
                                  '')
                              .trim();

                          return Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  FlutterFlowTheme.of(context).primary,
                                  const Color(0xFF1E6B52),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24.0)),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.08),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.fromLTRB(20.0, 20.0, 20.0, 22.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // Avatar / Logo de la clinique
                                Container(
                                  width: 64.0,
                                  height: 64.0,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.15),
                                        blurRadius: 8.0,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(32.0),
                                    child: photoUrl.isNotEmpty
                                        ? CachedNetworkImage(
                                            imageUrl: photoUrl,
                                            width: 64.0,
                                            height: 64.0,
                                            fit: BoxFit.cover,
                                            errorWidget: (context, url, error) => const Icon(
                                              Icons.local_hospital_rounded,
                                              color: Color(0xFF165C40),
                                              size: 32,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.local_hospital_rounded,
                                            color: Color(0xFF165C40),
                                            size: 32,
                                          ),
                                  ),
                                ),
                                const SizedBox(width: 16.0),
                                // Nom, Accroche & Statut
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
                                              color: Color(0xFF16CB83),
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 6.0),
                                          Flexible(
                                            child: Text(
                                              'Bonjour, $displayName',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.outfit(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.white.withOpacity(0.9),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4.0),
                                      Text(
                                        'Pilotez votre établissement',
                                        style: GoogleFonts.outfit(
                                          fontSize: 18.5,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                          height: 1.15,
                                        ),
                                      ),
                                      const SizedBox(height: 4.0),
                                      Text(
                                        'Suivez vos rendez-vous, l\'occupation des lits, les soins en cours et vos analyses en temps réel.',
                                        style: GoogleFonts.outfit(
                                          fontSize: 11.5,
                                          color: Colors.white.withOpacity(0.85),
                                          height: 1.3,
                                        ),
                                      ),
                                      const SizedBox(height: 8.0),
                                      Wrap(
                                        spacing: 8.0,
                                        runSpacing: 6.0,
                                        crossAxisAlignment: WrapCrossAlignment.center,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
                                            decoration: BoxDecoration(
                                              color: isValidated
                                                  ? const Color(0xFF16CB83).withOpacity(0.22)
                                                  : Colors.white.withOpacity(0.2),
                                              borderRadius: BorderRadius.circular(12.0),
                                              border: Border.all(
                                                color: isValidated ? const Color(0xFF16CB83) : Colors.white70,
                                                width: 1.0,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  isValidated ? Icons.verified_rounded : Icons.pending_outlined,
                                                  color: isValidated ? const Color(0xFF16CB83) : Colors.white,
                                                  size: 14.0,
                                                ),
                                                const SizedBox(width: 5.0),
                                                Text(
                                                  isValidated ? 'Clinique Validée' : 'En attente de validation',
                                                  style: GoogleFonts.outfit(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (city.isNotEmpty)
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withOpacity(0.15),
                                                borderRadius: BorderRadius.circular(12.0),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(Icons.location_on_rounded, color: Colors.white70, size: 12.0),
                                                  const SizedBox(width: 3.0),
                                                  Text(
                                                    city,
                                                    style: GoogleFonts.outfit(
                                                      fontSize: 11.0,
                                                      fontWeight: FontWeight.w500,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),

                  const SizedBox(height: 16.0),

                  // ─── GESTION GLOBALE, KPI & COURBES (Temps Réel) ───
                  _buildClinicGlobalDashboard(),

                  const SizedBox(height: 16.0),

                  // ─── 🚨 BANNIÈRE SERVICE DES URGENCES 24H/24 ───
                  _buildEmergencyServiceCard(context, currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Clinique'),

                  const SizedBox(height: 16.0),

                  // ─── 🏥 PÔLES & SERVICES DE L'ÉTABLISSEMENT ───
                  // Les pôles & services sont désormais affichés dans Mon Agenda.

                  const SizedBox(height: 16.0),

                  // Les raccourcis Lits, �quipe et Banque de Sang sont d�sormais dans Profil.
                  const SizedBox(height: 110.0), // Marge pour la barre de navigation
                ],
              ),
            ),

            // ─── NAVBAR FLOTTANTE ───
            Align(
              alignment: AlignmentDirectional.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.all(10.0),
                child: wrapWithModel(
                  model: _model.navBarClinicModel,
                  updateCallback: () => safeSetState(() {}),
                  child: const NavBarClinicWidget(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── 🚨 CARTE BANNIÈRE SERVICE DES URGENCES ───────────────────────────────

  Widget _buildEmergencyServiceCard(BuildContext context, String clinicName) {
    final uid = currentUserUid;
    if (uid.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('care_episodes')
            .where('clinic_id', isEqualTo: uid)
            .where('status', isEqualTo: 'active')
            .snapshots(),
        builder: (context, snap) {
          final allDocs = snap.data?.docs ?? [];
          final emergencyDocs = allDocs.where((d) {
            final data = d.data();
            final mode = (data['access_mode'] is String ? data['access_mode'] as String : '') ;
            final _sNameRaw = data['current_service_name'] ?? data['service_name'] ?? '';
            final sName = (_sNameRaw is String ? _sNameRaw : _sNameRaw.toString()).toLowerCase();
            return mode == 'urgence' || sName.contains('urgence');
          }).toList();

          final count = emergencyDocs.length;

          return Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFB91C1C), Color(0xFFDC2626), Color(0xFFEF4444)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFDC2626).withOpacity(0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => _openEmergencyService(context, clinicName),
                child: Padding(
                  padding: const EdgeInsets.all(18.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.15),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                            child: const Icon(Icons.emergency_rounded, color: Color(0xFFDC2626), size: 28),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'SERVICE DES URGENCES',
                                        style: GoogleFonts.outfit(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.25),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '24H/24',
                                        style: GoogleFonts.outfit(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Tri couleur (Rouge, Orange, Jaune, Vert) · Carte santé d\'urgence',
                                  style: GoogleFonts.outfit(
                                    fontSize: 11.5,
                                    color: Colors.white.withOpacity(0.9),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$count',
                                  style: GoogleFonts.outfit(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  'en cours',
                                  style: GoogleFonts.outfit(
                                    fontSize: 9.5,
                                    color: Colors.white.withOpacity(0.85),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _openEmergencyService(context, clinicName),
                              icon: const Icon(Icons.meeting_room_rounded, size: 16, color: Color(0xFFB91C1C)),
                              label: Text(
                                'Ouvrir les Urgences',
                                style: GoogleFonts.outfit(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFFB91C1C),
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _showEmergencyAdmissionDialog(context, clinicName),
                              icon: const Icon(Icons.person_add_alt_1_rounded, size: 16, color: Colors.white),
                              label: Text(
                                '+ Admission',
                                style: GoogleFonts.outfit(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Colors.white, width: 1.5),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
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
        },
      ),
    );
  }

  Future<void> _openEmergencyService(BuildContext context, String clinicName) async {
    final uid = currentUserUid;
    if (uid.isEmpty) return;

    await EstablishmentService.seedDefaultServicesIfEmpty(uid);

    final svcSnap = await FirebaseFirestore.instance
        .collection('clinics')
        .doc(uid)
        .collection('services')
        .get();

    String urgenceId = '';
    for (final doc in svcSnap.docs) {
      final d = doc.data();
      final code = ((d['code'] ?? d['type'] ?? '') as String).toLowerCase();
      final name = ((d['name'] ?? '') as String).toLowerCase();
      if (code == 'urgences' || name.contains('urgence')) {
        urgenceId = doc.id;
        break;
      }
    }

    if (urgenceId.isEmpty && svcSnap.docs.isNotEmpty) {
      urgenceId = svcSnap.docs.first.id;
    }

    if (!context.mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ServiceWorkspacePage(
          clinicId: uid,
          clinicName: clinicName,
          serviceId: urgenceId,
          serviceName: 'Urgences',
          role: 'chef_service',
        ),
      ),
    );
  }

  // ─── 🏥 LISTE DES PÔLES & SERVICES DE L'ÉTABLISSEMENT ─────────────────────

  Widget _buildServicesListSection(BuildContext context, String clinicName) {
    final uid = currentUserUid;
    if (uid.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 4.0,
                    height: 20.0,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F766E),
                      borderRadius: BorderRadius.circular(2.0),
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  Text(
                    'PÔLES & SERVICES DE L\'ÉTABLISSEMENT',
                    style: GoogleFonts.outfit(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: FlutterFlowTheme.of(context).primaryText,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
              IconButton(
                tooltip: 'Actualiser les services',
                icon: const Icon(Icons.refresh_rounded, size: 20, color: Color(0xFF0F766E)),
                onPressed: () async {
                  await EstablishmentService.seedDefaultServicesIfEmpty(uid);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Services synchronisés ✓'), backgroundColor: Color(0xFF0F766E)),
                    );
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 8.0),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('clinics')
                .doc(uid)
                .collection('services')
                .snapshots(),
            builder: (context, snap) {
              final docs = snap.data?.docs ?? [];
              if (docs.isEmpty) {
                EstablishmentService.seedDefaultServicesIfEmpty(uid);
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Center(
                    child: Text(
                      'Chargement des services...',
                      style: GoogleFonts.outfit(fontSize: 13, color: Colors.grey.shade600),
                    ),
                  ),
                );
              }

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: docs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8.0),
                itemBuilder: (context, i) {
                  final sDoc = docs[i];
                  final sData = sDoc.data();
                  final sName = (sData['name'] is String ? sData['name'] as String : sData['name']?.toString() ?? 'Service');
                  final _sTypeRaw = sData['type'] ?? sData['code'] ?? '';
                  final sType = (_sTypeRaw is String ? _sTypeRaw : _sTypeRaw.toString()).toLowerCase();
                  final is24h = sData['is_24h'] == true;

                  IconData sIcon = Icons.medical_services_rounded;
                  Color sColor = const Color(0xFF0F766E);

                  if (sType.contains('urgence')) {
                    sIcon = Icons.emergency_rounded;
                    sColor = const Color(0xFFDC2626);
                  } else if (sType.contains('mater')) {
                    sIcon = Icons.pregnant_woman_rounded;
                    sColor = const Color(0xFFDB2777);
                  } else if (sType.contains('chir')) {
                    sIcon = Icons.healing_rounded;
                    sColor = const Color(0xFF2563EB);
                  } else if (sType.contains('labo')) {
                    sIcon = Icons.biotech_rounded;
                    sColor = const Color(0xFFD97706);
                  } else if (sType.contains('pharma')) {
                    sIcon = Icons.local_pharmacy_rounded;
                    sColor = const Color(0xFF059669);
                  } else if (sType.contains('hospit') || sType.contains('lit')) {
                    sIcon = Icons.bed_rounded;
                    sColor = const Color(0xFF7C3AED);
                  } else if (sType.contains('caisse') || sType.contains('accueil')) {
                    sIcon = Icons.receipt_long_rounded;
                    sColor = const Color(0xFF475569);
                  }

                  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('care_episodes')
                        .where('clinic_id', isEqualTo: uid)
                        .where('current_service_id', isEqualTo: sDoc.id)
                        .where('status', isEqualTo: 'active')
                        .snapshots(),
                    builder: (context, epSnap) {
                      final activePatients = epSnap.data?.docs.length ?? 0;

                      return InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ServiceWorkspacePage(
                                clinicId: uid,
                                clinicName: clinicName,
                                serviceId: sDoc.id,
                                serviceName: sName,
                                role: 'chef_service',
                              ),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: sType.contains('urgence') ? Colors.red.shade200 : FlutterFlowTheme.of(context).alternate,
                              width: sType.contains('urgence') ? 1.5 : 1.0,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.02),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: sColor.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(sIcon, color: sColor, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            sName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.outfit(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              color: FlutterFlowTheme.of(context).primaryText,
                                            ),
                                          ),
                                        ),
                                        if (is24h) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: Colors.red.shade50,
                                              borderRadius: BorderRadius.circular(4),
                                              border: Border.all(color: Colors.red.shade200),
                                            ),
                                            child: Text('24h/24',
                                                style: GoogleFonts.outfit(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.red.shade700)),
                                          ),
                                        ],
                                      ],
                                    ),
                                    Text(
                                      activePatients == 0
                                          ? 'Aucun patient actuellement'
                                          : '$activePatients patient${activePatients > 1 ? 's' : ''} pris en charge',
                                      style: GoogleFonts.outfit(
                                        fontSize: 11.5,
                                        color: activePatients > 0 ? const Color(0xFF0F766E) : FlutterFlowTheme.of(context).secondaryText,
                                        fontWeight: activePatients > 0 ? FontWeight.w600 : FontWeight.normal,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showEmergencyAdmissionDialog(BuildContext context, String clinicName) async {
    await AdmissionDialogHelper.show(
      context: context,
      clinicId: currentUserUid,
      clinicName: clinicName,
      defaultServiceName: 'Urgences',
      isUrgenceDefault: true,
    );
  }

  DateTime? _parseClinicDate(Map<String, dynamic> d) {
    DateTime? rawToDate(dynamic raw) {
      if (raw is Timestamp) return raw.toDate().toLocal();
      if (raw is DateTime) return raw.toLocal();
      if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw).toLocal();
      if (raw is String && raw.trim().isNotEmpty) {
        final iso = DateTime.tryParse(raw.trim())?.toLocal();
        if (iso != null) return iso;
        final parts = raw.trim().split('/');
        if (parts.length == 3) {
          final day = int.tryParse(parts[0]);
          final month = int.tryParse(parts[1]);
          final year = int.tryParse(parts[2]);
          if (day != null && month != null && year != null) {
            return DateTime(year, month, day);
          }
        }
      }
      return null;
    }

    final updatedAt = rawToDate(d['updated_at'] ?? d['updatedAt']);
    final createdAt = rawToDate(
      d['created_at'] ?? d['createdAt'] ?? d['opened_at'] ?? d['timestamp'] ?? d['date'],
    );
    if (updatedAt != null && createdAt != null) {
      return updatedAt.isAfter(createdAt) ? updatedAt : createdAt;
    }
    return updatedAt ?? createdAt;
  }

  bool _isInSelectedPeriod(DateTime? dt, DateTime now) {
    if (dt == null) return false;
    if (_selectedPeriod == 'jour') {
      return dt.year == now.year && dt.month == now.month && dt.day == now.day;
    } else if (_selectedPeriod == 'semaine') {
      final startOfWeek = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: now.weekday - 1));
      final endOfWeek = startOfWeek.add(const Duration(days: 7));
      return !dt.isBefore(startOfWeek) && dt.isBefore(endOfWeek);
    } else if (_selectedPeriod == 'mois') {
      return dt.year == now.year && dt.month == now.month;
    } else {
      return dt.year == now.year;
    }
  }

  Widget _buildClinicGlobalDashboard() {
    if (currentUserUid.isEmpty) return const SizedBox.shrink();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _appointmentsStream,
      builder: (context, aptSnap) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _labOrdersStream,
          builder: (context, labSnap) {
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _episodesStream,
              builder: (context, epSnap) {
                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _bedsStream,
                  builder: (context, bedsSnap) {
                    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: _staffStream,
                      builder: (context, staffSnap) {
                        final now = DateTime.now();

                        // 1. Rendez-vous de la clinique
                        final allRdv = (aptSnap.data?.docs ?? []).where((d) {
                          final data = d.data();
                          final cId = data['clinic_uid'] as String? ?? data['clinic_id'] as String?;
                          final dId = data['doctor_uid'] as String?;
                          return cId == currentUserUid || dId == currentUserUid;
                        }).toList();

                        final periodRdv = allRdv.where((d) {
                          return _isInSelectedPeriod(_parseClinicDate(d.data()), now);
                        }).toList();

                        int rdvConfirmed = 0;
                        int rdvPending = 0;
                        for (final d in periodRdv) {
                          final st = (d.data()['status'] ?? '').toString().toLowerCase().trim();
                          if (st == 'confirmed' || st == 'confirmé' || st == 'accepted' || st == 'completed' || st == 'terminé') {
                            rdvConfirmed++;
                          } else if (st != 'cancelled' && st != 'canceled' && st != 'annulé' && st != 'refused') {
                            rdvPending++;
                          }
                        }

                        // 2. Épisodes de soins (Patients)
                        final allEpisodes = epSnap.data?.docs ?? [];
                        final periodEpisodes = allEpisodes.where((d) {
                          return _isInSelectedPeriod(_parseClinicDate(d.data()), now);
                        }).toList();

                        int activeEpisodes = 0;
                        int dischargedEpisodes = 0;
                        for (final d in allEpisodes) {
                          final st = (d.data()['status'] ?? '').toString().toLowerCase().trim();
                          if (st == 'active' || st == 'pending_consent') {
                            activeEpisodes++;
                          } else if (st == 'discharged') {
                            dischargedEpisodes++;
                          }
                        }

                        // 3. Analyses Labo
                        final allLabs = (labSnap.data?.docs ?? []).where((d) {
                          final data = d.data();
                          final cId = data['clinic_uid'] as String? ?? data['clinic_id'] as String?;
                          return cId == currentUserUid;
                        }).toList();

                        final periodLabs = allLabs.where((d) {
                          return _isInSelectedPeriod(_parseClinicDate(d.data()), now);
                        }).toList();

                        int labsDone = 0;
                        int labsPending = 0;
                        for (final d in periodLabs) {
                          final st = (d.data()['status'] ?? '').toString().toLowerCase().trim();
                          if (st == 'completed' || st == 'terminé' || st == 'done' || st == 'ready') {
                            labsDone++;
                          } else if (st != 'cancelled' && st != 'refused') {
                            labsPending++;
                          }
                        }

                        // 4. Lits & Personnel
                        final bedDocs = bedsSnap.data?.docs ?? [];
                        int freeBeds = 0;
                        int occupiedBeds = 0;
                        int cleaningBeds = 0;
                        for (final b in bedDocs) {
                          final st = (b.data()['status'] ?? 'libre').toString().toLowerCase().trim();
                          if (st == 'occupe' || st == 'occupé') {
                            occupiedBeds++;
                          } else if (st == 'nettoyage') {
                            cleaningBeds++;
                          } else {
                            freeBeds++;
                          }
                        }
                        final totalBeds = bedDocs.length;
                        final occupancyPct = totalBeds > 0
                            ? ((occupiedBeds / totalBeds) * 100).round()
                            : 0;
                        final staffCount = staffSnap.data?.docs.length ?? 0;

                        // 5. Points de la courbe selon période & métrique
                        int bucketCount = 7;
                        List<String> xLabels = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
                        if (_selectedPeriod == 'jour') {
                          bucketCount = 6;
                          xLabels = ['00h', '04h', '08h', '12h', '16h', '20h'];
                        } else if (_selectedPeriod == 'mois') {
                          bucketCount = 4;
                          xLabels = ['S1', 'S2', 'S3', 'S4'];
                        } else if (_selectedPeriod == 'annee') {
                          bucketCount = 12;
                          xLabels = ['J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];
                        }

                        final List<double> chartBuckets = List.filled(bucketCount, 0.0);

                        int? bucketIndexForDate(DateTime? dt) {
                          if (dt == null || !_isInSelectedPeriod(dt, now)) return null;
                          if (_selectedPeriod == 'jour') {
                            return (dt.hour ~/ 4).clamp(0, 5);
                          } else if (_selectedPeriod == 'semaine') {
                            return (dt.weekday - 1).clamp(0, 6);
                          } else if (_selectedPeriod == 'mois') {
                            return ((dt.day - 1) ~/ 7).clamp(0, 3);
                          } else {
                            return (dt.month - 1).clamp(0, 11);
                          }
                        }

                        final sourceDocs = _chartMetric == 'rdv'
                            ? periodRdv
                            : _chartMetric == 'patients'
                                ? periodEpisodes
                                : periodLabs;

                        for (final doc in sourceDocs) {
                          final idx = bucketIndexForDate(_parseClinicDate(doc.data()));
                          if (idx != null) {
                            chartBuckets[idx] += 1.0;
                          }
                        }

                        final maxBucketVal = chartBuckets.fold<double>(0.0, (m, v) => math.max(m, v));
                        final maxY = maxBucketVal <= 0 ? 5.0 : (maxBucketVal * 1.25);

                        final periodTitle = _selectedPeriod == 'jour'
                            ? 'Aujourd\'hui'
                            : _selectedPeriod == 'semaine'
                                ? 'Cette semaine'
                                : _selectedPeriod == 'mois'
                                    ? 'Ce mois'
                                    : 'Cette année';

                        final totalActivity = periodRdv.length + periodEpisodes.length + periodLabs.length;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ── EN-TÊTE + SÉLECTEUR DE PÉRIODE ──
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF0F766E).withOpacity(0.12),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: const Icon(Icons.analytics_rounded,
                                            color: Color(0xFF0F766E), size: 18),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Gestion globale',
                                        style: GoogleFonts.outfit(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: FlutterFlowTheme.of(context).primaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    periodTitle,
                                    style: GoogleFonts.outfit(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF0F766E),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color: FlutterFlowTheme.of(context).alternate),
                                ),
                                child: Row(
                                  children: [
                                    _buildPeriodChip('jour', 'Jour'),
                                    _buildPeriodChip('semaine', 'Semaine'),
                                    _buildPeriodChip('mois', 'Mois'),
                                    _buildPeriodChip('annee', 'Année'),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),

                            // ── CARTE ACTIVITÉ GLOBALE & CAPACITÉ LITS ──
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFF0F766E), Color(0xFF169E8E)],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(18),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF0F766E).withOpacity(0.25),
                                      blurRadius: 14,
                                      offset: const Offset(0, 6),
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
                                            const Icon(Icons.local_hospital_rounded,
                                                color: Colors.white, size: 18),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Activité ($periodTitle)',
                                              style: GoogleFonts.outfit(
                                                color: Colors.white.withOpacity(0.9),
                                                fontSize: 13,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                        InkWell(
                                          onTap: () => Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                                builder: (_) => const ClinicBedsPage()),
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 5),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withOpacity(0.18),
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  'Gérer les lits',
                                                  style: GoogleFonts.outfit(
                                                    color: Colors.white,
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                const SizedBox(width: 2),
                                                const Icon(Icons.chevron_right_rounded,
                                                    color: Colors.white, size: 15),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '$totalActivity actes',
                                          style: GoogleFonts.outfit(
                                            color: Colors.white,
                                            fontSize: 24,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              'Occupation lits',
                                              style: GoogleFonts.outfit(
                                                color: Colors.white70,
                                                fontSize: 10.5,
                                              ),
                                            ),
                                            Text(
                                              totalBeds > 0
                                                  ? '$occupiedBeds/$totalBeds ($occupancyPct%)'
                                                  : '0 lit configuré',
                                              style: GoogleFonts.outfit(
                                                color: Colors.white,
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        _buildActivityMiniBadge('RDV', '${periodRdv.length}'),
                                        const SizedBox(width: 8),
                                        _buildActivityMiniBadge('Soins actifs', '$activeEpisodes'),
                                        const SizedBox(width: 8),
                                        _buildActivityMiniBadge('Personnel', '$staffCount'),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),

                            // ── GRILLE KPI (4 CARTES : RDV, PATIENTS, ANALYSES, LITS) ──
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      _buildClinicKpiCard(
                                        title: 'Rendez-vous',
                                        value: '${periodRdv.length}',
                                        subtitle: '$rdvConfirmed confirmés · $rdvPending attente',
                                        icon: Icons.calendar_month_rounded,
                                        color: const Color(0xFF0F766E),
                                      ),
                                      const SizedBox(width: 10),
                                      _buildClinicKpiCard(
                                        title: 'Patients & Soins',
                                        value: '${periodEpisodes.length}',
                                        subtitle: '$activeEpisodes actifs · $dischargedEpisodes sortis',
                                        icon: Icons.people_alt_rounded,
                                        color: const Color(0xFF165AC5),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      _buildClinicKpiCard(
                                        title: 'Analyses Labo',
                                        value: '${periodLabs.length}',
                                        subtitle: '$labsDone terminées · $labsPending en cours',
                                        icon: Icons.biotech_rounded,
                                        color: const Color(0xFF00A651),
                                      ),
                                      const SizedBox(width: 10),
                                      _buildClinicKpiCard(
                                        title: 'Lits disponibles',
                                        value: '$freeBeds',
                                        subtitle: '$occupiedBeds occupés · $cleaningBeds nettoyage',
                                        icon: Icons.bed_rounded,
                                        color: freeBeds == 0 && totalBeds > 0
                                            ? const Color(0xFFE53935)
                                            : const Color(0xFFE67E22),
                                        onTap: () => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                              builder: (_) => const ClinicBedsPage()),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // ── COURBE D'ÉVOLUTION (RDV / PATIENTS / ANALYSES) ──
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                      color: FlutterFlowTheme.of(context).alternate),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.03),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Évolution',
                                          style: GoogleFonts.outfit(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: FlutterFlowTheme.of(context).primaryText,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.all(3),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF7F9FA),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Row(
                                            children: [
                                              _buildMetricToggle('rdv', 'RDV'),
                                              _buildMetricToggle('patients', 'Patients'),
                                              _buildMetricToggle('analyses', 'Analyses'),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    SizedBox(
                                      height: 185,
                                      child: LineChart(
                                        LineChartData(
                                          minY: 0,
                                          maxY: maxY,
                                          gridData: FlGridData(
                                            show: true,
                                            drawVerticalLine: false,
                                            horizontalInterval: maxY / 4,
                                            getDrawingHorizontalLine: (val) => FlLine(
                                              color: Colors.grey.withOpacity(0.15),
                                              strokeWidth: 1,
                                            ),
                                          ),
                                          borderData: FlBorderData(show: false),
                                          titlesData: FlTitlesData(
                                            topTitles: const AxisTitles(
                                                sideTitles: SideTitles(showTitles: false)),
                                            rightTitles: const AxisTitles(
                                                sideTitles: SideTitles(showTitles: false)),
                                            leftTitles: AxisTitles(
                                              sideTitles: SideTitles(
                                                showTitles: true,
                                                reservedSize: 32,
                                                interval: maxY / 4,
                                                getTitlesWidget: (val, meta) {
                                                  if (val == 0) {
                                                    return Text('0',
                                                        style: GoogleFonts.outfit(
                                                            fontSize: 10,
                                                            color: Colors.grey));
                                                  }
                                                  return Text(
                                                    val.round().toString(),
                                                    style: GoogleFonts.outfit(
                                                        fontSize: 10,
                                                        color: Colors.grey[600]),
                                                  );
                                                },
                                              ),
                                            ),
                                            bottomTitles: AxisTitles(
                                              sideTitles: SideTitles(
                                                showTitles: true,
                                                interval: 1,
                                                getTitlesWidget: (val, meta) {
                                                  final idx = val.toInt();
                                                  if (idx < 0 || idx >= xLabels.length) {
                                                    return const SizedBox.shrink();
                                                  }
                                                  return Padding(
                                                    padding: const EdgeInsets.only(top: 6),
                                                    child: Text(
                                                      xLabels[idx],
                                                      style: GoogleFonts.outfit(
                                                        fontSize: 10.5,
                                                        color: Colors.grey[700],
                                                        fontWeight: FontWeight.w500,
                                                      ),
                                                    ),
                                                  );
                                                },
                                              ),
                                            ),
                                          ),
                                          lineBarsData: [
                                            LineChartBarData(
                                              spots: List.generate(
                                                chartBuckets.length,
                                                (i) => FlSpot(i.toDouble(), chartBuckets[i]),
                                              ),
                                              isCurved: true,
                                              preventCurveOverShooting: true,
                                              color: _chartMetric == 'rdv'
                                                  ? const Color(0xFF0F766E)
                                                  : _chartMetric == 'patients'
                                                      ? const Color(0xFF165AC5)
                                                      : const Color(0xFF00A651),
                                              barWidth: 3,
                                              dotData: const FlDotData(show: true),
                                              belowBarData: BarAreaData(
                                                show: true,
                                                gradient: LinearGradient(
                                                  begin: Alignment.topCenter,
                                                  end: Alignment.bottomCenter,
                                                  colors: [
                                                    (_chartMetric == 'rdv'
                                                            ? const Color(0xFF0F766E)
                                                            : _chartMetric == 'patients'
                                                                ? const Color(0xFF165AC5)
                                                                : const Color(0xFF00A651))
                                                        .withOpacity(0.24),
                                                    Colors.transparent,
                                                  ],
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
                          ],
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildPeriodChip(String key, String label) {
    final active = _selectedPeriod == key;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => safeSetState(() => _selectedPeriod = key),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF0F766E) : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.outfit(
              fontSize: 12.5,
              fontWeight: active ? FontWeight.bold : FontWeight.w500,
              color: active ? Colors.white : FlutterFlowTheme.of(context).secondaryText,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetricToggle(String key, String label) {
    final active = _chartMetric == key;
    return GestureDetector(
      onTap: () => safeSetState(() => _chartMetric = key),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF0F766E) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 11,
            fontWeight: active ? FontWeight.bold : FontWeight.w500,
            color: active ? Colors.white : FlutterFlowTheme.of(context).secondaryText,
          ),
        ),
      ),
    );
  }

  Widget _buildActivityMiniBadge(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.14),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: Colors.white70,
                fontSize: 10,
              ),
            ),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClinicKpiCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: FlutterFlowTheme.of(context).alternate),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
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
                  color: color.withOpacity(0.1),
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
                      value,
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: FlutterFlowTheme.of(context).primaryText,
                      ),
                    ),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: FlutterFlowTheme.of(context).primaryText,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 10,
                        color: FlutterFlowTheme.of(context).secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
