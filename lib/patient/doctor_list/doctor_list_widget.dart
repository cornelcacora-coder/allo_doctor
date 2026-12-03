import '/components/nav_bar_user_widget.dart';
import '/flutter_flow/anim3d.dart';
import '/flutter_flow/buttons3d.dart';
import '/components/header_waves_background.dart';
import '/components/notification_bell_widget.dart';
import '/components/theme_toggle_button.dart';
import '/components/avatar_image_widget.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/app_i18n.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'doctor_list_model.dart';
export 'doctor_list_model.dart';

class DoctorListWidget extends StatefulWidget {
  const DoctorListWidget({super.key, this.initialQuery});

  final String? initialQuery;

  static String routeName = 'DoctorList';
  static String routePath = '/doctorList';

  @override
  State<DoctorListWidget> createState() => _DoctorListWidgetState();
}

class _DoctorListWidgetState extends State<DoctorListWidget> {
  late DoctorListModel _model;
  final scaffoldKey = GlobalKey<ScaffoldState>();

  String _selectedFilter = 'Tous'; // 'Tous', 'Disponible', 'Domicile', 'Téléconsultation'
  String _selectedSpecialty = 'Toutes';

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => DoctorListModel());
    _model.textController ??= TextEditingController(text: widget.initialQuery ?? '');
    _model.textFieldFocusNode ??= FocusNode();

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
    AppI18n.instance.addListener(_onLanguageChanged);
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    AppI18n.instance.removeListener(_onLanguageChanged);
    _model.dispose();
    super.dispose();
  }

  String _normalize(String input) {
    var s = input.toLowerCase();
    s = s.replaceAll(RegExp(r'[éèêë]'), 'e');
    s = s.replaceAll(RegExp(r'[àâä]'), 'a');
    s = s.replaceAll(RegExp(r'[îï]'), 'i');
    s = s.replaceAll(RegExp(r'[ôö]'), 'o');
    s = s.replaceAll(RegExp(r'[ùûü]'), 'u');
    s = s.replaceAll(RegExp(r'[ç]'), 'c');
    s = s.replaceAll('ophtam', 'ophtalm');
    return s;
  }

  bool _isAvailable(Map<String, dynamic> data) {
    final isAvail = data['is_available'] ?? data['isAvailable'];
    if (isAvail != null) {
      if (isAvail is bool && !isAvail) return false;
      final s = isAvail.toString().toLowerCase().trim();
      if (s == 'false' || s == '0' || s == 'non') return false;
    }
    final isOnline = data['is_online'] ?? data['isOnline'];
    if (isOnline != null) {
      if (isOnline is bool && !isOnline) return false;
      if (isOnline.toString().toLowerCase().trim() == 'false') return false;
    }
    final reason = (data['unavailability_reason'] ?? data['unavailabilityReason'] ?? '').toString().trim();
    if (reason.isNotEmpty) return false;
    final status = (data['status'] ?? '').toString().toLowerCase().trim();
    if (status == 'indisponible' || status == 'absent' || status == 'offline' || status == 'occupe' || status == 'occupé') {
      return false;
    }
    return true;
  }

  bool _offersHomeVisit(Map<String, dynamic> data) {
    final feeHome = (data['feeHome'] ?? data['fee_home'] ?? data['price_home'] ?? '').toString().trim();
    if (feeHome.isNotEmpty && feeHome != '0' && feeHome != 'null') return true;

    final offersHome = data['offers_home'] ?? data['home_visit'] ?? data['visite_domicile'] ?? data['domicile'];
    if (offersHome is bool && offersHome) return true;
    if (offersHome != null && (offersHome.toString().toLowerCase() == 'true' || offersHome.toString() == '1')) return true;

    final consultMode = (data['consult_mode'] ?? '').toString().toLowerCase();
    if (consultMode.contains('domicile')) return true;

    final consultModes = data['consult_modes'];
    if (consultModes is List && consultModes.any((m) => m.toString().toLowerCase().contains('domicile'))) return true;

    final bio = (data['bio'] ?? '').toString().toLowerCase();
    final specialty = (data['specialty'] ?? '').toString().toLowerCase();
    final slots = (data['slots'] ?? '').toString().toLowerCase();
    if (bio.contains('domicile') || specialty.contains('domicile') || slots.contains('domicile')) return true;

    return false;
  }

  bool _offersTeleconsult(Map<String, dynamic> data) {
    final feeTele = (data['feeTele'] ?? data['fee_tele'] ?? data['price_tele'] ?? '').toString().trim();
    if (feeTele.isNotEmpty && feeTele != '0' && feeTele != 'null') return true;

    final offersTele = data['offers_teleconsult'] ?? data['teleconsult'] ?? data['teleconsultation'] ?? data['tele_consult'];
    if (offersTele is bool && offersTele) return true;
    if (offersTele != null && (offersTele.toString().toLowerCase() == 'true' || offersTele.toString() == '1')) return true;

    final consultMode = (data['consult_mode'] ?? '').toString().toLowerCase();
    if (consultMode.contains('tele') || consultMode.contains('télé')) return true;

    final consultModes = data['consult_modes'];
    if (consultModes is List && consultModes.any((m) => m.toString().toLowerCase().contains('tele') || m.toString().toLowerCase().contains('télé'))) return true;

    final bio = (data['bio'] ?? '').toString().toLowerCase();
    final specialty = (data['specialty'] ?? '').toString().toLowerCase();
    if (bio.contains('tele') || bio.contains('télé') || specialty.contains('tele') || specialty.contains('télé')) return true;

    return true; // Par défaut, la majorité des praticiens supportent l'appel/téléconsultation
  }

  bool _matchesSpecialty(String docSpecialty, String targetSpecialty) {
    if (targetSpecialty == 'Toutes') return true;
    final normDoc = _normalize(docSpecialty);
    final normTarget = _normalize(targetSpecialty);
    return normDoc.contains(normTarget);
  }

  String _filterLabel(String key) {
    switch (key) {
      case 'Tous':
        return AppI18n.instance.t('filter_all');
      case 'Disponible':
        return AppI18n.instance.t('filter_available');
      case 'Domicile':
        return AppI18n.instance.t('filter_home');
      case 'Téléconsultation':
        return AppI18n.instance.t('filter_teleconsult');
      default:
        return key;
    }
  }

  String _specLabel(String key) {
    switch (key) {
      case 'Toutes':
        return AppI18n.instance.t('all_specialties');
      case 'Généraliste':
        return AppI18n.instance.t('spec_general');
      case 'Pédiatrie':
        return AppI18n.instance.t('spec_pediatrics');
      case 'Cardiologie':
        return AppI18n.instance.t('spec_cardiology');
      case 'Ophtalmologie':
        return AppI18n.instance.t('spec_ophthalmology');
      case 'Gynécologie':
        return AppI18n.instance.t('spec_gynecology');
      case 'Dermatologie':
        return AppI18n.instance.t('spec_dermatology');
      case 'Dentiste':
        return AppI18n.instance.t('spec_dentist');
      default:
        return key;
    }
  }

  Widget _buildModeChip(String label, IconData icon, bool isSelected) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () => safeSetState(() => _selectedFilter = label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 13.0, vertical: 7.5),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF007560)
              : FlutterFlowTheme.of(context).secondaryBackground,
          borderRadius: BorderRadius.circular(20.0),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF007560)
                : (isDark ? const Color(0xFF2E3E38) : const Color(0xFFD6EAE0)),
            width: 1.3,
          ),
          boxShadow: isSelected
              ? const [
                  BoxShadow(
                    color: Color(0x280F7A63),
                    blurRadius: 6.0,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15.0,
              color: isSelected
                  ? Colors.white
                  : (isDark ? const Color(0xFF81B2A3) : const Color(0xFF007560)),
            ),
            const SizedBox(width: 5.0),
            Text(
              _filterLabel(label),
              style: GoogleFonts.outfit(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected
                    ? Colors.white
                    : (isDark ? Colors.white : const Color(0xFF132A20)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatarFallback(String name) {
    final initial = name.isNotEmpty ? name.trim()[0].toUpperCase() : 'D';
    return Container(
      width: 52.0,
      height: 52.0,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF007560), Color(0xFF00A884)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Text(
          initial,
          style: GoogleFonts.outfit(
            fontSize: 22.0,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(150.0),
          child: AppBar(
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
                      children: [
                        Image.asset(
                          'assets/images/physics.png',
                          width: 35.0,
                          height: 35.0,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(width: 10.0),
                        Text(
                          AppI18n.instance.t('doctor'),
                          style: FlutterFlowTheme.of(context).bodyMedium.override(
                                font: GoogleFonts.outfit(
                                  fontWeight: FontWeight.w600,
                                ),
                                color: FlutterFlowTheme.of(context).onPrimary,
                                fontSize: 18.0,
                                letterSpacing: 0.0,
                                fontWeight: FontWeight.w600,
                                lineHeight: 1.5,
                              ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        NotificationBellWidget(
                          iconColor: FlutterFlowTheme.of(context).onPrimary,
                          size: 22.0,
                        ),
                      ],
                    ),
                  ],
                ),
                Text(
                  AppI18n.instance.t('doctor_subtitle'),
                  style: FlutterFlowTheme.of(context).bodySmall.override(
                        font: GoogleFonts.outfit(
                          fontWeight: FlutterFlowTheme.of(context).bodySmall.fontWeight,
                        ),
                        color: FlutterFlowTheme.of(context).onprimary80,
                        letterSpacing: 0.0,
                        lineHeight: 1.5,
                      ),
                ),
                Container(
                  height: 40.0,
                  decoration: BoxDecoration(
                    color: FlutterFlowTheme.of(context).secondaryBackground,
                    borderRadius: BorderRadius.circular(9999.0),
                    shape: BoxShape.rectangle,
                  ),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(20.0, 6.0, 6.0, 6.0),
                    child: Row(
                      mainAxisSize: MainAxisSize.max,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Field3D(child: TextFormField(
                            controller: _model.textController,
                            focusNode: _model.textFieldFocusNode,
                            onChanged: (_) => safeSetState(() {}),
                            autofocus: false,
                            obscureText: false,
                            decoration: InputDecoration(
                              isDense: true,
                              hintText: AppI18n.instance.t('search_doctor_hint'),
                              hintStyle: FlutterFlowTheme.of(context).labelMedium.override(
                                    font: GoogleFonts.outfit(),
                                    letterSpacing: 0.0,
                                  ),
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              errorBorder: InputBorder.none,
                              focusedErrorBorder: InputBorder.none,
                            ),
                            style: FlutterFlowTheme.of(context).bodyMedium.override(
                                  font: GoogleFonts.outfit(),
                                  letterSpacing: 0.0,
                                ),
                          )),
                        ),
                        Icon(
                          Icons.search_sharp,
                          color: FlutterFlowTheme.of(context).secondary,
                          size: 24.0,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            actions: const [],
            centerTitle: false,
            toolbarHeight: double.infinity,
            elevation: 4.0,
          ),
        ),
        body: Stack(
          children: [
            Column(
              mainAxisSize: MainAxisSize.max,
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 1,
                  child: SingleChildScrollView(
                    primary: false,
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppI18n.instance.t('find_a_doctor'),
                            style: FlutterFlowTheme.of(context).labelLarge.override(
                                  font: GoogleFonts.outfit(
                                    fontWeight: FontWeight.bold,
                                  ),
                                  color: FlutterFlowTheme.of(context).secondaryText,
                                  letterSpacing: 0.0,
                                  fontWeight: FontWeight.bold,
                                  lineHeight: 1.4,
                                ),
                          ),
                          const SizedBox(height: 10.0),

                          // ─── 1. FILTRES PRINCIPAUX : WRAP AUTO-ADAPTATIF (SANS COUPURE) ───
                          Wrap(
                            spacing: 8.0,
                            runSpacing: 8.0,
                            children: [
                              _buildModeChip('Tous', Icons.person_outline, _selectedFilter == 'Tous'),
                              _buildModeChip('Disponible', Icons.event_available_rounded, _selectedFilter == 'Disponible'),
                              _buildModeChip('Domicile', Icons.home_outlined, _selectedFilter == 'Domicile'),
                              _buildModeChip('Téléconsultation', Icons.videocam_outlined, _selectedFilter == 'Téléconsultation'),
                            ],
                          ),
                          const SizedBox(height: 12.0),

                          // ─── 2. FILTRE PAR SPÉCIALITÉ MÉDICALE : WRAP MULTI-LIGNES PROFESSIONNEL ───
                          Wrap(
                            spacing: 6.0,
                            runSpacing: 6.0,
                            children: [
                              'Toutes',
                              'Généraliste',
                              'Pédiatrie',
                              'Cardiologie',
                              'Ophtalmologie',
                              'Gynécologie',
                              'Dermatologie',
                              'Dentiste',
                            ].map((spec) {
                              final isSelected = _selectedSpecialty == spec;
                              return GestureDetector(
                                onTap: () => safeSetState(() => _selectedSpecialty = spec),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.5),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color(0xFF007560).withValues(alpha: 0.15)
                                        : FlutterFlowTheme.of(context).secondaryBackground,
                                    borderRadius: BorderRadius.circular(16.0),
                                    border: Border.all(
                                      color: isSelected
                                          ? const Color(0xFF007560)
                                          : FlutterFlowTheme.of(context).alternate,
                                      width: isSelected ? 1.4 : 1.0,
                                    ),
                                  ),
                                  child: Text(
                                    _specLabel(spec),
                                    style: GoogleFonts.outfit(
                                      fontSize: 12.0,
                                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                      color: isSelected
                                          ? const Color(0xFF007560)
                                          : FlutterFlowTheme.of(context).primaryText,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14.0),

                          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                            stream: FirebaseFirestore.instance
                                .collection('practitioners')
                                .snapshots(),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState == ConnectionState.waiting) {
                                return Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(40.0),
                                    child: CircularProgressIndicator(
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        FlutterFlowTheme.of(context).primary,
                                      ),
                                    ),
                                  ),
                                );
                              }

                              if (snapshot.hasError) {
                                return Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(24.0),
                                    child: Text(
                                      AppI18n.instance.t('error_loading_doctors'),
                                      textAlign: TextAlign.center,
                                      style: FlutterFlowTheme.of(context).bodySmall,
                                    ),
                                  ),
                                );
                              }

                              final docs = snapshot.data?.docs ?? [];
                              final searchQuery = _model.textController?.text.trim() ?? '';

                              final filtered = docs.where((doc) {
                                final data = doc.data();
                                final type = (data['type'] ?? data['role'] ?? '').toString().toLowerCase().trim();
                                if (type.isNotEmpty &&
                                    type != 'medecin' &&
                                    type != 'doctor' &&
                                    type != 'médecin') {
                                  return false;
                                }

                                final status = (data['status'] as String?)?.toLowerCase().trim() ?? '';
                                // Médecin pas encore vérifié par l'administrateur, refusé ou bloqué : masqué.
                                if (const ['refuse', 'refusé', 'rejeté', 'rejete', 'bloque', 'bloqué', 'en_attente', 'pending'].contains(status)) {
                                  return false;
                                }

                                final name = (data['name'] ?? data['nom'] ?? data['displayName'] ?? data['display_name'] ?? '').toString();
                                final specialty = (data['specialty'] ?? data['specialite'] ?? '').toString();
                                final city = (data['city'] ?? data['ville'] ?? '').toString();
                                final phone = (data['phone'] ?? data['telephone'] ?? data['docNumber'] ?? '').toString();
                                final bio = (data['bio'] ?? '').toString();

                                // Filtre 1 : Recherche texte
                                if (searchQuery.isNotEmpty) {
                                  final normalizedQuery = _normalize(searchQuery);
                                  final terms = normalizedQuery.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
                                  final target = _normalize('$name $specialty $city $phone $bio');
                                  for (final term in terms) {
                                    if (!target.contains(term)) return false;
                                  }
                                }

                                // Filtre 2 : Mode sélectionné (Tous, Disponible, Domicile, Téléconsultation)
                                if (_selectedFilter == 'Disponible') {
                                  if (!_isAvailable(data)) return false;
                                } else if (_selectedFilter == 'Domicile') {
                                  if (!_offersHomeVisit(data)) return false;
                                } else if (_selectedFilter == 'Téléconsultation') {
                                  if (!_offersTeleconsult(data)) return false;
                                }

                                // Filtre 3 : Spécialité médicale
                                if (_selectedSpecialty != 'Toutes') {
                                  if (!_matchesSpecialty(specialty, _selectedSpecialty)) return false;
                                }

                                // Filtre 4 : Ville
                                final _selDocCity = FFAppState().selectedCity;
                                if (_selDocCity.isNotEmpty && _selDocCity != 'Toutes') {
                                  final docCity = (data['city'] ?? data['ville'] ?? '').toString().toLowerCase().replaceAll('-', ' ');
                                  final qCity = _selDocCity.toLowerCase().replaceAll('-', ' ');
                                  if (!docCity.contains(qCity) && !qCity.contains(docCity.split(',').first.trim())) return false;
                                }

                                return true;
                              }).toList();

                              if (filtered.isEmpty) {
                                return Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(vertical: 36.0, horizontal: 20.0),
                                  decoration: BoxDecoration(
                                    color: FlutterFlowTheme.of(context).secondaryBackground,
                                    borderRadius: BorderRadius.circular(16.0),
                                    border: Border.all(
                                      color: FlutterFlowTheme.of(context).alternate,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Container(
                                        width: 56.0,
                                        height: 56.0,
                                        decoration: const BoxDecoration(
                                          color: Color(0x1B39D2C0),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.medical_services_outlined,
                                          color: FlutterFlowTheme.of(context).primary,
                                          size: 28.0,
                                        ),
                                      ),
                                      const SizedBox(height: 12.0),
                                      Text(
                                        AppI18n.instance.t('no_doctor_found'),
                                        textAlign: TextAlign.center,
                                        style: FlutterFlowTheme.of(context).titleMedium.override(
                                              font: GoogleFonts.outfit(
                                                fontWeight: FontWeight.bold,
                                              ),
                                              fontSize: 15.0,
                                            ),
                                      ),
                                      const SizedBox(height: 6.0),
                                      Text(
                                        'Modifiez vos filtres ou vos critères de recherche pour afficher plus de médecins.',
                                        textAlign: TextAlign.center,
                                        style: FlutterFlowTheme.of(context).bodySmall.override(
                                              font: GoogleFonts.outfit(),
                                              color: FlutterFlowTheme.of(context).secondaryText,
                                              fontSize: 12.0,
                                            ),
                                      ),
                                      const SizedBox(height: 14.0),
                                      TextButton3D.icon(
                                        onPressed: () {
                                          safeSetState(() {
                                            _selectedFilter = 'Tous';
                                            _selectedSpecialty = 'Toutes';
                                            _model.textController?.clear();
                                          });
                                        },
                                        icon: const Icon(Icons.refresh_rounded, size: 16.0),
                                        label: Text(AppI18n.instance.t('reset_filters')),
                                        style: TextButton.styleFrom(
                                          foregroundColor: FlutterFlowTheme.of(context).primary,
                                          textStyle: GoogleFonts.outfit(fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }

                              return Column(
                                mainAxisSize: MainAxisSize.min,
                                children: filtered.map((docSnap) {
                                  final data = docSnap.data();
                                  final docUid = (data['uid'] as String?) ?? (data['id'] as String?) ?? docSnap.id;
                                  final docName = (data['name'] as String?)?.trim().isNotEmpty == true
                                      ? data['name'] as String
                                      : ((data['nom'] as String?)?.trim().isNotEmpty == true
                                          ? data['nom'] as String
                                          : 'Dr. Médecin');
                                  final specialty = (data['specialty'] as String?)?.trim().isNotEmpty == true
                                      ? data['specialty'] as String
                                      : 'Médecin Généraliste';
                                  final city = (data['city'] as String?)?.trim().isNotEmpty == true
                                      ? data['city'] as String
                                      : ((data['ville'] as String?)?.trim().isNotEmpty == true
                                          ? data['ville'] as String
                                          : 'Brazzaville');
                                  final phone = (data['phone'] as String?)?.trim().isNotEmpty == true
                                      ? data['phone'] as String
                                      : ((data['telephone'] as String?)?.trim().isNotEmpty == true
                                          ? data['telephone'] as String
                                          : '');
                                  final photoUrl = (data['photoUrl'] as String?) ?? (data['photo_url'] as String?) ?? '';
                                  final docNumber = (data['docNumber'] as String?) ?? '';
                                  final isAvailable = _isAvailable(data);
                                  final offersHome = _offersHomeVisit(data);
                                  final offersTele = _offersTeleconsult(data);
                                  final unavailabilityReason = (data['unavailability_reason'] as String?) ?? '';
                                  final availableAt = (data['available_at'] as String?) ?? '';

                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12.0),
                                    child: InkWell(
                                      splashColor: Colors.transparent,
                                      focusColor: Colors.transparent,
                                      hoverColor: Colors.transparent,
                                      highlightColor: Colors.transparent,
                                      onTap: () async {
                                        context.pushNamed(
                                          DoctorViewWidget.routeName,
                                          queryParameters: {
                                            'doctorName': docName,
                                            'specialty': specialty,
                                            'city': city,
                                            'phone': phone,
                                            'photoUrl': photoUrl,
                                            'docNumber': docNumber,
                                            'doctorId': docUid,
                                            'isAvailable': isAvailable ? 'true' : 'false',
                                            'unavailabilityReason': unavailabilityReason,
                                            'availableAt': availableAt,
                                          },
                                        );
                                      },
                                      child: Material(
                                        color: Colors.transparent,
                                        elevation: 2.0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12.0),
                                        ),
                                        child: Container(
                                          width: double.infinity,
                                          decoration: BoxDecoration(
                                            color: FlutterFlowTheme.of(context).secondaryBackground,
                                            borderRadius: BorderRadius.circular(12.0),
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.all(12.0),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.max,
                                              children: [
                                                Container(
                                                  width: 52.0,
                                                  height: 52.0,
                                                  decoration: BoxDecoration(
                                                    borderRadius: BorderRadius.circular(12.0),
                                                    color: const Color(0xFFF1F5F9),
                                                  ),
                                                  child: ClipRRect(
                                                    borderRadius: BorderRadius.circular(12.0),
                                                    child: AvatarImageWidget(
                                                      imageUrl: photoUrl,
                                                      width: 52.0,
                                                      height: 52.0,
                                                      fit: BoxFit.cover,
                                                      placeholder: _buildAvatarFallback(docName),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 12.0),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Row(
                                                        children: [
                                                          Expanded(
                                                            child: Text(
                                                              docName,
                                                              maxLines: 1,
                                                              overflow: TextOverflow.ellipsis,
                                                              style: FlutterFlowTheme.of(context).labelLarge.override(
                                                                    font: GoogleFonts.outfit(
                                                                      fontWeight: FontWeight.w600,
                                                                    ),
                                                                    color: FlutterFlowTheme.of(context).primaryText,
                                                                  ),
                                                            ),
                                                          ),
                                                          const Icon(
                                                            Icons.verified_rounded,
                                                            color: Color(0xFF00A884),
                                                            size: 18.0,
                                                          ),
                                                        ],
                                                      ),
                                                      const SizedBox(height: 2.0),
                                                      Text(
                                                        specialty,
                                                        style: FlutterFlowTheme.of(context).bodyMedium.override(
                                                              font: GoogleFonts.outfit(
                                                                fontWeight: FontWeight.w600,
                                                              ),
                                                              color: const Color(0xFFBF9719),
                                                              fontSize: 12.0,
                                                            ),
                                                      ),
                                                      const SizedBox(height: 6.0),

                                                      // ─── BADGES EN WRAP ANTI-DÉBORDEMENT ───
                                                      Wrap(
                                                        spacing: 5.0,
                                                        runSpacing: 4.0,
                                                        crossAxisAlignment: WrapCrossAlignment.center,
                                                        children: [
                                                          Row(
                                                            mainAxisSize: MainAxisSize.min,
                                                            children: [
                                                              Icon(
                                                                Icons.location_on_rounded,
                                                                color: FlutterFlowTheme.of(context).secondaryText,
                                                                size: 13.0,
                                                              ),
                                                              const SizedBox(width: 2.0),
                                                              ConstrainedBox(
                                                                constraints: const BoxConstraints(maxWidth: 90.0),
                                                                child: Text(
                                                                  city,
                                                                  maxLines: 1,
                                                                  overflow: TextOverflow.ellipsis,
                                                                  style: FlutterFlowTheme.of(context).bodySmall.override(
                                                                        font: GoogleFonts.outfit(),
                                                                        color: FlutterFlowTheme.of(context).secondaryText,
                                                                        fontSize: 11.0,
                                                                      ),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                          if (offersHome)
                                                            Container(
                                                              padding: const EdgeInsets.symmetric(horizontal: 5.0, vertical: 2.0),
                                                              decoration: BoxDecoration(
                                                                color: const Color(0xFFEFFBF4),
                                                                borderRadius: BorderRadius.circular(4.0),
                                                                border: Border.all(color: const Color(0xFFC7ECDA), width: 0.8),
                                                              ),
                                                              child: Text(
                                                                AppI18n.instance.t('badge_home'),
                                                                style: GoogleFonts.outfit(
                                                                  fontSize: 9.0,
                                                                  fontWeight: FontWeight.w700,
                                                                  color: const Color(0xFF007560),
                                                                ),
                                                              ),
                                                            ),
                                                          if (offersTele)
                                                            Container(
                                                              padding: const EdgeInsets.symmetric(horizontal: 5.0, vertical: 2.0),
                                                              decoration: BoxDecoration(
                                                                color: const Color(0xFFF0F7FF),
                                                                borderRadius: BorderRadius.circular(4.0),
                                                                border: Border.all(color: const Color(0xFFCCE4FF), width: 0.8),
                                                              ),
                                                              child: Text(
                                                                AppI18n.instance.t('badge_teleconsult'),
                                                                style: GoogleFonts.outfit(
                                                                  fontSize: 9.0,
                                                                  fontWeight: FontWeight.w700,
                                                                  color: const Color(0xFF0084FF),
                                                                ),
                                                              ),
                                                            ),
                                                          Container(
                                                            padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.5),
                                                            decoration: BoxDecoration(
                                                              color: isAvailable ? const Color(0x2319BF82) : const Color(0x23E53935),
                                                              borderRadius: BorderRadius.circular(5.0),
                                                              border: Border.all(
                                                                color: isAvailable
                                                                    ? const Color(0xFF00A884).withValues(alpha: 0.4)
                                                                    : const Color(0xFFE53935).withValues(alpha: 0.4),
                                                                width: 0.8,
                                                              ),
                                                            ),
                                                            child: Row(
                                                              mainAxisSize: MainAxisSize.min,
                                                              children: [
                                                                Container(
                                                                  width: 6.0,
                                                                  height: 6.0,
                                                                  decoration: BoxDecoration(
                                                                    color: isAvailable ? const Color(0xFF00A884) : const Color(0xFFE53935),
                                                                    shape: BoxShape.circle,
                                                                  ),
                                                                ),
                                                                const SizedBox(width: 3.5),
                                                                Text(
                                                                  isAvailable
                                                                      ? AppI18n.instance.t('filter_available')
                                                                      : (unavailabilityReason.isNotEmpty
                                                                          ? AppI18n.instance.t('unavailable_short')
                                                                          : AppI18n.instance.t('unavailable')),
                                                                  style: GoogleFonts.outfit(
                                                                    fontSize: 9.5,
                                                                    fontWeight: FontWeight.w700,
                                                                    color: isAvailable ? const Color(0xFF00A884) : const Color(0xFFE53935),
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
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Align(
              alignment: const AlignmentDirectional(0.0, 1.0),
              child: wrapWithModel(
                model: _model.navBarUserModel,
                updateCallback: () => safeSetState(() {}),
                child: const NavBarUserWidget(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
