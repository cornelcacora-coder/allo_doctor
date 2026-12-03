// Profile User page – redesigné et entièrement localisé
import '/auth/firebase_auth/auth_util.dart';
import '/components/header_waves_background.dart';
import '/auth/role_guard.dart';
import '/components/avatar_image_widget.dart';
import '/doctor/components/doctor_profile_sections.dart';
import '/patient/components/active_care_episodes_section.dart';
import '/flutter_flow/app_i18n.dart';
import '/pharmacy/journal/pharmacy_journal_widget.dart';
import '/clinique/clinic_team_page.dart';
import '/clinique/clinic_beds_page.dart';
import '/clinique/clinic_blood_bank_page.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import '/main.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'profile_user_model.dart';
export 'profile_user_model.dart';

class ProfileUserWidget extends StatefulWidget {
  const ProfileUserWidget({super.key});

  static String routeName = 'ProfileUser';
  static String routePath = '/profileUser';

  @override
  State<ProfileUserWidget> createState() => _ProfileUserWidgetState();
}

class _ProfileUserWidgetState extends State<ProfileUserWidget> {
  late ProfileUserModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => ProfileUserModel());
    // Populate user info from auth utilities
    _model.photoUrl = currentUserPhoto;
    _model.displayName = currentUserDisplayName;
    _model.email = currentUserEmail;
    // Load role asynchronously
    _loadUserRole();
    // Listen for language changes
    AppI18n.instance.addListener(_onLanguageChanged);
  }

  Future<void> _loadUserRole() async {
    if (currentUserUid.isNotEmpty) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUserUid)
            .get();
        final data = doc.data();
        if (mounted && data != null) {
          setState(() {
            _model.role = data['role']?.toString() ?? _model.role ?? '';
            final fsPhoto = (data['photoUrl'] as String?) ??
                (data['photo_url'] as String?) ??
                '';
            if (fsPhoto.isNotEmpty) {
              _model.photoUrl = fsPhoto;
            }
            final fsName = (data['displayName'] as String?) ??
                (data['name'] as String?) ??
                (data['nom'] as String?) ??
                '';
            if (fsName.isNotEmpty) {
              _model.displayName = fsName;
            }
            final fsBio = (data['feeTeleconsult']?.toString().trim() ?? '');
            if (fsBio.isNotEmpty) {
              _model.feeTeleconsult = fsBio;
            }
            final fsHome = (data['feeHome']?.toString().trim() ?? '');
            if (fsHome.isNotEmpty) {
              _model.feeHome = fsHome;
            }
            final fsClinic = (data['feeClinic']?.toString().trim() ?? '');
            if (fsClinic.isNotEmpty) {
              _model.feeClinic = fsClinic;
            }
            final fsSlots = (data['slots']?.toString().trim() ?? '');
            final fsHours = (data['hours']?.toString().trim() ?? '');
            if (fsSlots.isNotEmpty) {
              _model.slots = fsSlots;
            } else if (fsHours.isNotEmpty) {
              _model.slots = fsHours;
            }
            _model.doctorData = Map<String, dynamic>.from(data);
            if (data['is_available'] is bool) {
              _model.isPharmacyAvailable = data['is_available'] as bool;
            } else if (data['is_open'] is bool) {
              _model.isPharmacyAvailable = data['is_open'] as bool;
            }
          });
        }
        final resolvedRole = await currentUserRole();
        if (mounted && resolvedRole != null && resolvedRole.isNotEmpty) {
          setState(() {
            _model.role = resolvedRole;
          });
        }
        // Fallback doctor fields from practitioners collection
        if (resolvedRole == 'medecin') {
          final practDoc = await FirebaseFirestore.instance
              .collection('practitioners')
              .doc(currentUserUid)
              .get();
          final pData = practDoc.data();
          if (mounted && pData != null) {
            setState(() {
              _model.doctorData = {
                ...?_model.doctorData,
                ...pData,
              };
              final pTele = pData['feeTeleconsult']?.toString().trim() ?? '';
              if ((_model.feeTeleconsult ?? '').isEmpty && pTele.isNotEmpty) {
                _model.feeTeleconsult = pTele;
              }
              final pHome = pData['feeHome']?.toString().trim() ?? '';
              if ((_model.feeHome ?? '').isEmpty && pHome.isNotEmpty) {
                _model.feeHome = pHome;
              }
              final pClinic = pData['feeClinic']?.toString().trim() ?? '';
              if ((_model.feeClinic ?? '').isEmpty && pClinic.isNotEmpty) {
                _model.feeClinic = pClinic;
              }
              final pSlots = (pData['slots']?.toString().trim() ?? '').isNotEmpty
                  ? pData['slots'].toString().trim()
                  : (pData['hours']?.toString().trim() ?? '');
              if ((_model.slots ?? '').isEmpty && pSlots.isNotEmpty) {
                _model.slots = pSlots;
              }
            });
          }
        } else if (resolvedRole == 'pharmacie') {
          final pharmaDoc = await FirebaseFirestore.instance
              .collection('pharmacies')
              .doc(currentUserUid)
              .get();
          final pData = pharmaDoc.data();
          if (mounted && pData != null) {
            setState(() {
              if (pData['is_available'] is bool) {
                _model.isPharmacyAvailable = pData['is_available'] as bool;
              } else if (pData['is_open'] is bool) {
                _model.isPharmacyAvailable = pData['is_open'] as bool;
              }
            });
          }
        }
      } catch (_) {}
    }
  }

  bool get _isDoctor {
    if (normalizeRole(_model.role) == 'medecin') return true;
    final r = (_model.role ?? '').toLowerCase();
    return r.contains('doc') ||
        r.contains('med') ||
        r.contains('méd') ||
        r.contains('pratic');
  }

  bool get _isPharmacy {
    if (normalizeRole(_model.role) == 'pharmacie') return true;
    final r = (_model.role ?? '').toLowerCase();
    return r.contains('pharma');
  }

  bool get _isClinic {
    if (normalizeRole(_model.role) == 'clinique') return true;
    final r = (_model.role ?? '').toLowerCase();
    return r.contains('cliniq') || r.contains('clinic') || r.contains('hopital') || r.contains('hôpital');
  }

  bool get _isLivreurRole => (_model.role ?? '').toLowerCase().contains('livreur');

  @override
  void dispose() {
    AppI18n.instance.removeListener(_onLanguageChanged);
    _model.dispose();
    super.dispose();
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          flexibleSpace: const HeaderWavesBackground(),
          automaticallyImplyLeading: false,
          leading: Navigator.of(context).canPop()
              ? IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                  onPressed: () => context.safePop(),
                )
              : null,
          title: Text(
            AppI18n.instance.t('profile'),
            style: FlutterFlowTheme.of(context).titleLarge.override(
                  font: GoogleFonts.outfit(
                    fontWeight: FontWeight.w500,
                    fontStyle:
                        FlutterFlowTheme.of(context).titleLarge.fontStyle,
                  ),
                  color: Colors.white,
                  fontSize: 18.0,
                ),
          ),
          actions: const [],
          centerTitle: false,
          elevation: 4.0,
        ),
        body: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 24),
              // Avatar et nom
              Center(
                child: Column(
                  children: [
                    ClipOval(
                      child: AvatarImageWidget(
                        imageUrl: _model.photoUrlOrEmpty,
                        width: 96.0,
                        height: 96.0,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _model.displayNameOrEmpty,
                      style: FlutterFlowTheme.of(context)
                          .headlineSmall
                          .override(
                            font: GoogleFonts.outfit(
                              fontWeight: FontWeight.bold,
                            ),
                            color: FlutterFlowTheme.of(context).primaryText,
                            fontSize: 22.0,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Infos email / rôle
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Text(
                  _model.email != null && _model.email!.isNotEmpty
                      ? '${_model.email} • ${AppI18n.instance.t('role')}: ${_model.roleOrEmpty}'
                      : AppI18n.instance.t('no_account'),
                  textAlign: TextAlign.center,
                  style: FlutterFlowTheme.of(context).labelSmall.override(
                        font: GoogleFonts.outfit(fontWeight: FontWeight.w500),
                        color: FlutterFlowTheme.of(context).secondaryText,
                        fontSize: 13.0,
                      ),
                ),
              ),
              const SizedBox(height: 16),
              if (!_isDoctor && !_isPharmacy && !_isClinic && !_isLivreurRole)
                const ActiveCareEpisodesSection(),
              if (_isDoctor) ...[
                const DoctorProfileSectionsWidget(),
                // Tarifs
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16.0, vertical: 8.0),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color:
                          FlutterFlowTheme.of(context).secondaryBackground,
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(
                        color: FlutterFlowTheme.of(context).alternate,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                AppI18n.instance.t('doc_fees_title'),
                                style: FlutterFlowTheme.of(context)
                                    .headlineSmall
                                    .override(
                                      font: GoogleFonts.outfit(
                                          fontWeight: FontWeight.w600),
                                      color: FlutterFlowTheme.of(context)
                                          .primaryText,
                                      fontSize: 14.0,
                                    ),
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.edit,
                                  size: 16,
                                  color: FlutterFlowTheme.of(context)
                                      .secondaryText,
                                ),
                                onPressed: () =>
                                    _showEditDoctorFeesDialog(context),
                              ),
                            ],
                          ),
                          Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: FlutterFlowTheme.of(context)
                                  .primaryBackground,
                              borderRadius: BorderRadius.circular(8.0),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14.0),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.local_hospital_outlined,
                                        color: FlutterFlowTheme.of(context)
                                            .tertiary,
                                        size: 22.0,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        AppI18n.instance
                                            .t('doc_teleconsult_upper'),
                                        style: FlutterFlowTheme.of(context)
                                            .bodySmall
                                            .override(
                                              font: GoogleFonts.outfit(
                                                  fontWeight: FontWeight.w500),
                                              color:
                                                  FlutterFlowTheme.of(context)
                                                      .tertiary,
                                              fontSize: 12.0,
                                            ),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    decoration: BoxDecoration(
                                      color: FlutterFlowTheme.of(context)
                                          .accent2,
                                      borderRadius: BorderRadius.circular(6.0),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    child: Text(
                                      '${(_model.feeTeleconsult != null && _model.feeTeleconsult!.isNotEmpty) ? _model.feeTeleconsult! : '2000'} F CFA',
                                      style: FlutterFlowTheme.of(context)
                                          .bodyMedium
                                          .override(
                                            font: GoogleFonts.outfit(
                                                fontWeight: FontWeight.w600),
                                            color: FlutterFlowTheme.of(context)
                                                .success,
                                            fontSize: 12.0,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: FlutterFlowTheme.of(context)
                                  .primaryBackground,
                              borderRadius: BorderRadius.circular(8.0),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14.0),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.home_outlined,
                                        color: FlutterFlowTheme.of(context)
                                            .tertiary,
                                        size: 22.0,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        AppI18n.instance.t('doc_home_upper'),
                                        style: FlutterFlowTheme.of(context)
                                            .bodySmall
                                            .override(
                                              font: GoogleFonts.outfit(
                                                  fontWeight: FontWeight.w500),
                                              color:
                                                  FlutterFlowTheme.of(context)
                                                      .tertiary,
                                              fontSize: 12.0,
                                            ),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    decoration: BoxDecoration(
                                      color: FlutterFlowTheme.of(context)
                                          .accent2,
                                      borderRadius: BorderRadius.circular(6.0),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    child: Text(
                                      '${(_model.feeHome != null && _model.feeHome!.isNotEmpty) ? _model.feeHome! : '2000'} F CFA',
                                      style: FlutterFlowTheme.of(context)
                                          .bodyMedium
                                          .override(
                                            font: GoogleFonts.outfit(
                                                fontWeight: FontWeight.w600),
                                            color: FlutterFlowTheme.of(context)
                                                .success,
                                            fontSize: 12.0,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: FlutterFlowTheme.of(context)
                                  .primaryBackground,
                              borderRadius: BorderRadius.circular(8.0),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14.0),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.medical_services_outlined,
                                        color: FlutterFlowTheme.of(context)
                                            .tertiary,
                                        size: 22.0,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        AppI18n.instance
                                            .t('doc_clinic_upper'),
                                        style: FlutterFlowTheme.of(context)
                                            .bodySmall
                                            .override(
                                              font: GoogleFonts.outfit(
                                                  fontWeight: FontWeight.w500),
                                              color:
                                                  FlutterFlowTheme.of(context)
                                                      .tertiary,
                                              fontSize: 12.0,
                                            ),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    decoration: BoxDecoration(
                                      color: FlutterFlowTheme.of(context)
                                          .accent2,
                                      borderRadius: BorderRadius.circular(6.0),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    child: Text(
                                      '${(_model.feeClinic != null && _model.feeClinic!.isNotEmpty) ? _model.feeClinic! : '2000'} F CFA',
                                      style: FlutterFlowTheme.of(context)
                                          .bodyMedium
                                          .override(
                                            font: GoogleFonts.outfit(
                                                fontWeight: FontWeight.w600),
                                            color: FlutterFlowTheme.of(context)
                                                .success,
                                            fontSize: 12.0,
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
                ),
                // Créneau & Disponibilités
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16.0, vertical: 8.0),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color:
                          FlutterFlowTheme.of(context).secondaryBackground,
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(
                        color: FlutterFlowTheme.of(context).alternate,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                AppI18n.instance.t('doc_slots_avail'),
                                style: FlutterFlowTheme.of(context)
                                    .headlineSmall
                                    .override(
                                      font: GoogleFonts.outfit(
                                          fontWeight: FontWeight.w600),
                                      color: FlutterFlowTheme.of(context)
                                          .primaryText,
                                      fontSize: 14.0,
                                    ),
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.edit,
                                  size: 16,
                                  color: FlutterFlowTheme.of(context)
                                      .secondaryText,
                                ),
                                onPressed: () =>
                                    _showEditDoctorScheduleDialog(context),
                              ),
                            ],
                          ),
                          Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: FlutterFlowTheme.of(context)
                                  .primaryBackground,
                              borderRadius: BorderRadius.circular(8.0),
                            ),
                            padding: const EdgeInsets.all(14.0),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.calendar_month_rounded,
                                  color: Color(0xFF0F8A7E),
                                  size: 20.0,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    (_model.slots != null &&
                                            _model.slots!.isNotEmpty)
                                        ? _model.slots!
                                        : '8h - 14h',
                                    style: GoogleFonts.outfit(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                      color: FlutterFlowTheme.of(context)
                                          .primaryText,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              if (_isPharmacy || _isClinic) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16.0, vertical: 8.0),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: FlutterFlowTheme.of(context).secondaryBackground,
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(
                        color: FlutterFlowTheme.of(context).alternate,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14.0),
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: FlutterFlowTheme.of(context).primaryBackground,
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14.0),
                          child: Row(
                            mainAxisSize: MainAxisSize.max,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.max,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.perm_contact_cal,
                                    color:
                                        FlutterFlowTheme.of(context).tertiary,
                                    size: 22.0,
                                  ),
                                  const SizedBox(width: 6.0),
                                  Column(
                                    mainAxisSize: MainAxisSize.max,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Disponibilité',
                                        style: FlutterFlowTheme.of(context)
                                            .bodySmall
                                            .override(
                                              font: GoogleFonts.outfit(
                                                fontWeight: FontWeight.w500,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .bodySmall
                                                        .fontStyle,
                                              ),
                                              color:
                                                  FlutterFlowTheme.of(context)
                                                      .tertiary,
                                              fontSize: 12.0,
                                              letterSpacing: 0.0,
                                              fontWeight: FontWeight.w500,
                                            ),
                                      ),
                                      Text(
                                        _model.isPharmacyAvailable
                                            ? 'Actuellement disponible'
                                            : 'Actuellement indisponible',
                                        style: FlutterFlowTheme.of(context)
                                            .labelSmall
                                            .override(
                                              font: GoogleFonts.outfit(
                                                fontWeight: FontWeight.w500,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .labelSmall
                                                        .fontStyle,
                                              ),
                                              color:
                                                  FlutterFlowTheme.of(context)
                                                      .secondaryText,
                                              fontSize: 12.0,
                                              letterSpacing: 0.0,
                                              fontWeight: FontWeight.w500,
                                              lineHeight: 1.4,
                                            ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Switch.adaptive(
                                value: _model.isPharmacyAvailable,
                                onChanged: (newValue) async {
                                  safeSetState(() =>
                                      _model.isPharmacyAvailable = newValue);
                                  if (currentUserUid.isNotEmpty) {
                                    try {
                                      await FirebaseFirestore.instance
                                          .collection('users')
                                          .doc(currentUserUid)
                                          .set({
                                        'is_open': newValue,
                                        'is_available': newValue,
                                      }, SetOptions(merge: true));
                                      await FirebaseFirestore.instance
                                          .collection('pharmacies')
                                          .doc(currentUserUid)
                                          .set({
                                        'is_open': newValue,
                                        'is_available': newValue,
                                        'is_guard': newValue,
                                      }, SetOptions(merge: true));
                                    } catch (_) {}
                                  }
                                },
                                activeColor:
                                    FlutterFlowTheme.of(context).primary,
                                activeTrackColor:
                                    FlutterFlowTheme.of(context).accent2,
                                inactiveTrackColor:
                                    FlutterFlowTheme.of(context).alternate,
                                inactiveThumbColor: FlutterFlowTheme.of(context)
                                    .secondaryBackground,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              // Liste d'actions
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.menu_book_rounded,
                          color: FlutterFlowTheme.of(context).primary),
                      title: Text(AppI18n.instance.t('doc_journal_title'),
                          style: FlutterFlowTheme.of(context).titleMedium),
                      subtitle: Text(
                        _isDoctor
                            ? AppI18n.instance.t('doc_journal_sub_doctor')
                            : _isPharmacy
                                ? AppI18n.instance.t('doc_journal_sub_pharma')
                                : _isClinic
                                    ? 'Suivi des patients et dossiers cliniques'
                                    : AppI18n.instance.t('doc_journal_sub_patient'),
                        style: FlutterFlowTheme.of(context).bodySmall,
                      ),
                      trailing: Icon(Icons.chevron_right_rounded,
                          color: FlutterFlowTheme.of(context).secondaryText),
                      onTap: () {
                        if (_isDoctor) {
                          context.pushNamed('DoctorJournal');
                        } else if (_isPharmacy) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PharmacyJournalWidget(),
                            ),
                          );
                        } else if (_isClinic) {
                          context.pushNamed('ClinicPatients');
                        } else {
                          context.pushNamed('PatientDocuments');
                        }
                      },
                    ),
                    if (_isClinic)
                      ListTile(
                        leading: const Icon(Icons.groups_rounded,
                            color: Color(0xFF007560)),
                        title: Text('Équipe du personnel',
                            style: FlutterFlowTheme.of(context).titleMedium),
                        subtitle: Text(
                          'Gérer toute l\'équipe, inviter et assigner les rôles',
                          style: FlutterFlowTheme.of(context).bodySmall,
                        ),
                        trailing: Icon(Icons.chevron_right_rounded,
                            color: FlutterFlowTheme.of(context).secondaryText),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ClinicTeamPage()),
                          );
                        },
                      ),
                    if (_isClinic)
                      ListTile(
                        leading: const Icon(Icons.bed_outlined,
                            color: Color(0xFF007560)),
                        title: Text('Gestion des lits & Chambres',
                            style: FlutterFlowTheme.of(context).titleMedium),
                        subtitle: Text(
                          'Suivre les lits libres, occupés et en nettoyage',
                          style: FlutterFlowTheme.of(context).bodySmall,
                        ),
                        trailing: Icon(Icons.chevron_right_rounded,
                            color: FlutterFlowTheme.of(context).secondaryText),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ClinicBedsPage()),
                          );
                        },
                      ),
                    if (_isClinic)
                      ListTile(
                        leading: const Icon(Icons.bloodtype_outlined,
                            color: Color(0xFFCC0F0F)),
                        title: Text('Banque de Sang',
                            style: FlutterFlowTheme.of(context).titleMedium),
                        subtitle: Text(
                          'Gérer vos stocks par groupe sanguin et demandes',
                          style: FlutterFlowTheme.of(context).bodySmall,
                        ),
                        trailing: Icon(Icons.chevron_right_rounded,
                            color: FlutterFlowTheme.of(context).secondaryText),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ClinicBloodBankPage()),
                          );
                        },
                      ),
                    if (_isClinic)
                      ListTile(
                        leading: const Icon(Icons.add_circle_outline_rounded,
                            color: Color(0xFF007560)),
                        title: Text('Nouveau Service ou Examen',
                            style: FlutterFlowTheme.of(context).titleMedium),
                        subtitle: Text(
                          'Définir les prestations et tarifs de votre établissement',
                          style: FlutterFlowTheme.of(context).bodySmall,
                        ),
                        trailing: Icon(Icons.chevron_right_rounded,
                            color: FlutterFlowTheme.of(context).secondaryText),
                        onTap: () => _showAddServiceDialog(context),
                      ),
                    ListTile(
                      leading: Icon(Icons.edit_rounded,
                          color: FlutterFlowTheme.of(context).primary),
                      title: Text(AppI18n.instance.t('edit_profile'),
                          style: FlutterFlowTheme.of(context).titleMedium),
                      trailing: Icon(Icons.chevron_right_rounded,
                          color: FlutterFlowTheme.of(context).secondaryText),
                      onTap: () async {
                        await context.pushNamed(
                          ProfileEditWidget.routeName,
                          queryParameters: {
                            'role': serializeParam(
                              _model.role,
                              ParamType.String,
                            ),
                          }.withoutNulls,
                        );
                        await _loadUserRole();
                      },
                    ),
                    ListTile(
                      leading: Icon(Icons.translate,
                          color: FlutterFlowTheme.of(context).primary),
                      title: Text(AppI18n.instance.t('lang_display'),
                          style: FlutterFlowTheme.of(context).titleMedium),
                      trailing: Icon(Icons.chevron_right_rounded,
                          color: FlutterFlowTheme.of(context).secondaryText),
                      onTap: () async =>
                          await _showLanguageAndDisplaySheet(context),
                    ),
                    ListTile(
                      leading: Icon(Icons.lock_outline_rounded,
                          color: FlutterFlowTheme.of(context).primary),
                      title: Text(AppI18n.instance.t('privacy_security'),
                          style: FlutterFlowTheme.of(context).titleMedium),
                      trailing: Icon(Icons.chevron_right_rounded,
                          color: FlutterFlowTheme.of(context).secondaryText),
                      onTap: () async =>
                          await _showPrivacySecuritySheet(context),
                    ),
                    ListTile(
                      leading: Icon(Icons.help_outline_rounded,
                          color: FlutterFlowTheme.of(context).primary),
                      title: Text(AppI18n.instance.t('help_support'),
                          style: FlutterFlowTheme.of(context).titleMedium),
                      trailing: Icon(Icons.chevron_right_rounded,
                          color: FlutterFlowTheme.of(context).secondaryText),
                      onTap: () async => await _showHelpSupportSheet(context),
                    ),
                    const Divider(thickness: 1),
                    ListTile(
                      leading: Icon(Icons.logout_rounded,
                          color: FlutterFlowTheme.of(context).error),
                      title: Text(
                        AppI18n.instance.t('logout'),
                        style: FlutterFlowTheme.of(context)
                            .titleMedium
                            .override(
                              color: FlutterFlowTheme.of(context).error,
                            ),
                      ),
                      onTap: () async {
                        await FirebaseAuth.instance.signOut();
                        if (context.mounted) {
                          context.goNamed(WelcomeWidget.routeName);
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showLanguageAndDisplaySheet(BuildContext context) async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: FlutterFlowTheme.of(context).secondaryBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            final isDark =
                Theme.of(sheetContext).brightness == Brightness.dark;
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppI18n.instance.t('lang_display'),
                    style: FlutterFlowTheme.of(sheetContext).titleLarge,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppI18n.instance.t('choose_language'),
                    style: FlutterFlowTheme.of(sheetContext).labelMedium,
                  ),
                  const SizedBox(height: 8),
                  ...AppI18n.supportedLanguages.map((lang) {
                    final selected =
                        AppI18n.instance.languageCode == lang.code;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        lang.nativeName,
                        style: FlutterFlowTheme.of(sheetContext).bodyLarge,
                      ),
                      trailing: selected
                          ? Icon(Icons.check_circle_rounded,
                              color: FlutterFlowTheme.of(sheetContext).primary)
                          : const Icon(Icons.circle_outlined),
                      onTap: () async {
                        await AppI18n.instance
                            .setLanguage(lang.code, userUid: currentUserUid);
                        setSheetState(() {});
                        if (sheetContext.mounted) {
                          Navigator.pop(sheetContext);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                AppI18n.instance.t('language_updated'),
                              ),
                            ),
                          );
                        }
                      },
                    );
                  }),
                  const Divider(),
                  Text(
                    AppI18n.instance.t('appearance'),
                    style: FlutterFlowTheme.of(sheetContext).labelMedium,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      isDark
                          ? AppI18n.instance.t('dark_mode')
                          : AppI18n.instance.t('light_mode'),
                      style: FlutterFlowTheme.of(sheetContext).bodyLarge,
                    ),
                    value: isDark,
                    activeThumbColor: FlutterFlowTheme.of(sheetContext).primary,
                    onChanged: (val) {
                      MyApp.of(context)
                          .setThemeMode(val ? ThemeMode.dark : ThemeMode.light);
                      setSheetState(() {});
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showPrivacySecuritySheet(BuildContext context) async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: FlutterFlowTheme.of(context).secondaryBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppI18n.instance.t('privacy_security'),
                style: FlutterFlowTheme.of(sheetContext).titleLarge,
              ),
              const SizedBox(height: 12),
              Text(
                AppI18n.instance.t('privacy_info'),
                style: FlutterFlowTheme.of(sheetContext).bodyMedium,
              ),
              const SizedBox(height: 16),
              if (currentUserEmail.isNotEmpty)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.lock_reset_rounded,
                      color: FlutterFlowTheme.of(sheetContext).primary),
                  title: Text(
                    AppI18n.instance.t('reset_password'),
                    style: FlutterFlowTheme.of(sheetContext).bodyLarge,
                  ),
                  onTap: () async {
                    try {
                      await FirebaseAuth.instance
                          .sendPasswordResetEmail(email: currentUserEmail);
                      if (sheetContext.mounted) {
                        Navigator.pop(sheetContext);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              AppI18n.instance.t('reset_password_sent'),
                            ),
                          ),
                        );
                      }
                    } catch (_) {}
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showHelpSupportSheet(BuildContext context) async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: FlutterFlowTheme.of(context).secondaryBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppI18n.instance.t('help_support'),
                style: FlutterFlowTheme.of(sheetContext).titleLarge,
              ),
              const SizedBox(height: 12),
              Text(
                AppI18n.instance.t('help_info'),
                style: FlutterFlowTheme.of(sheetContext).bodyMedium,
              ),
              const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    child: Text(AppI18n.instance.t('close')),
                  ),
                ),
              ],
            ),
          );
        },
      );
    }

  Future<void> _showEditDoctorFeesDialog(BuildContext context) async {
    final feeTeleconsultController = TextEditingController(
      text: (_model.feeTeleconsult != null &&
              _model.feeTeleconsult!.isNotEmpty)
          ? _model.feeTeleconsult!
          : '2000',
    );
    final feeHomeController = TextEditingController(
      text: (_model.feeHome != null && _model.feeHome!.isNotEmpty)
          ? _model.feeHome!
          : '2000',
    );
    final feeClinicController = TextEditingController(
      text: (_model.feeClinic != null && _model.feeClinic!.isNotEmpty)
          ? _model.feeClinic!
          : '2000',
    );
    bool isSaving = false;

    await showModalBottomSheet(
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
                    Text(
                      AppI18n.instance.t('doc_fees_title'),
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: FlutterFlowTheme.of(ctx).primaryText,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close,
                          color: FlutterFlowTheme.of(ctx).secondaryText),
                      onPressed: () => Navigator.pop(modalCtx),
                    ),
                  ],
                ),
                const Divider(height: 20),
                TextField(
                  controller: feeTeleconsultController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText:
                        '${AppI18n.instance.t('doc_teleconsult_upper')} (F CFA)',
                    prefixIcon: Icon(Icons.local_hospital_outlined,
                        color: FlutterFlowTheme.of(ctx).tertiary),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: feeHomeController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText:
                        '${AppI18n.instance.t('doc_home_upper')} (F CFA)',
                    prefixIcon: Icon(Icons.home_outlined,
                        color: FlutterFlowTheme.of(ctx).tertiary),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: feeClinicController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText:
                        '${AppI18n.instance.t('doc_clinic_upper')} (F CFA)',
                    prefixIcon: Icon(Icons.medical_services_outlined,
                        color: FlutterFlowTheme.of(ctx).tertiary),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    icon: isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.check, color: Colors.white),
                    label: Text(
                      AppI18n.instance.t('save'),
                      style: GoogleFonts.outfit(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontSize: 14),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: FlutterFlowTheme.of(ctx).tertiary,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: isSaving
                        ? null
                        : () async {
                            final uid = currentUserUid.isNotEmpty
                                ? currentUserUid
                                : (currentUser?.uid ?? '');
                            if (uid.isEmpty) return;
                            setModalState(() => isSaving = true);
                            final newTele =
                                feeTeleconsultController.text.trim();
                            final newHome = feeHomeController.text.trim();
                            final newClinic = feeClinicController.text.trim();
                            try {
                              final payload = {
                                'feeTeleconsult': newTele,
                                'feeHome': newHome,
                                'feeClinic': newClinic,
                                'updated_at': FieldValue.serverTimestamp(),
                              };
                              await FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(uid)
                                  .set(payload, SetOptions(merge: true));
                              await FirebaseFirestore.instance
                                  .collection('User')
                                  .doc(uid)
                                  .set(payload, SetOptions(merge: true));
                              await FirebaseFirestore.instance
                                  .collection('practitioners')
                                  .doc(uid)
                                  .set(payload, SetOptions(merge: true));
                              if (mounted) {
                                setState(() {
                                  _model.feeTeleconsult = newTele;
                                  _model.feeHome = newHome;
                                  _model.feeClinic = newClinic;
                                });
                              }
                              if (modalCtx.mounted) Navigator.pop(modalCtx);
                            } catch (_) {
                              setModalState(() => isSaving = false);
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
    feeTeleconsultController.dispose();
    feeHomeController.dispose();
    feeClinicController.dispose();
  }

  Future<void> _showEditDoctorScheduleDialog(BuildContext context) async {
    final slotsController = TextEditingController(
      text: (_model.slots != null && _model.slots!.isNotEmpty)
          ? _model.slots!
          : '8h - 14h',
    );
    final presetSlots = [
      '8h - 12h',
      '8h - 14h',
      '8h - 18h',
      '14h - 18h',
      '9h - 17h',
      '24h / 24h',
    ];
    bool isSaving = false;

    await showModalBottomSheet(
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
                    Text(
                      AppI18n.instance.t('doc_slots_avail'),
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: FlutterFlowTheme.of(ctx).primaryText,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close,
                          color: FlutterFlowTheme.of(ctx).secondaryText),
                      onPressed: () => Navigator.pop(modalCtx),
                    ),
                  ],
                ),
                const Divider(height: 20),
                TextField(
                  controller: slotsController,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.calendar_month_rounded,
                        color: Color(0xFF0F8A7E)),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: presetSlots.map((preset) {
                    return ActionChip(
                      label: Text(preset),
                      onPressed: () {
                        setModalState(() => slotsController.text = preset);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    icon: isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.check, color: Colors.white),
                    label: Text(
                      AppI18n.instance.t('save'),
                      style: GoogleFonts.outfit(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontSize: 14),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F8A7E),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: isSaving
                        ? null
                        : () async {
                            final uid = currentUserUid.isNotEmpty
                                ? currentUserUid
                                : (currentUser?.uid ?? '');
                            if (uid.isEmpty) return;
                            setModalState(() => isSaving = true);
                            final newSlots = slotsController.text.trim().isNotEmpty
                                ? slotsController.text.trim()
                                : '8h - 14h';
                            try {
                              final payload = {
                                'slots': newSlots,
                                'hours': newSlots,
                                'horaires': newSlots,
                                'schedule': newSlots,
                                'updated_at': FieldValue.serverTimestamp(),
                              };
                              await FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(uid)
                                  .set(payload, SetOptions(merge: true));
                              await FirebaseFirestore.instance
                                  .collection('User')
                                  .doc(uid)
                                  .set(payload, SetOptions(merge: true));
                              await FirebaseFirestore.instance
                                  .collection('practitioners')
                                  .doc(uid)
                                  .set(payload, SetOptions(merge: true));
                              if (mounted) {
                                setState(() => _model.slots = newSlots);
                              }
                              if (modalCtx.mounted) Navigator.pop(modalCtx);
                            } catch (_) {
                              setModalState(() => isSaving = false);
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
    slotsController.dispose();
  }

  Future<void> _showAddServiceDialog(BuildContext context) async {
    final nomCtrl = TextEditingController();
    final prixCtrl = TextEditingController();
    String selectedType = 'Consultation';
    const types = [
      'Consultation',
      'Examen biologique',
      'Imagerie / Radio',
      'Chirurgie',
      'Urgence',
      'Pédiatrie',
      'Maternité',
      'Kinésithérapie',
      'Psychologie',
      'Autre',
    ];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF007560).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.add_circle_outline_rounded, color: Color(0xFF007560), size: 22),
              ),
              const SizedBox(width: 10),
              Text('Nouveau Service', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nomCtrl,
                  decoration: InputDecoration(
                    labelText: 'Nom du service / examen',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    prefixIcon: const Icon(Icons.medical_services_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: selectedType,
                  decoration: InputDecoration(
                    labelText: 'Type',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  items: types.map((t) => DropdownMenuItem(value: t, child: Text(t, style: GoogleFonts.outfit()))).toList(),
                  onChanged: (v) => setDialogState(() => selectedType = v ?? selectedType),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: prixCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Tarif (FCFA)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    prefixIcon: const Icon(Icons.payments_outlined),
                    suffixText: 'FCFA',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF007560),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                final nom = nomCtrl.text.trim();
                final prix = int.tryParse(prixCtrl.text.trim()) ?? 0;
                if (nom.isEmpty) return;
                final uid = currentUserUid;
                if (uid.isNotEmpty) {
                  await FirebaseFirestore.instance
                      .collection('clinics')
                      .doc(uid)
                      .collection('services')
                      .add({
                    'name': nom,
                    'type': selectedType,
                    'price': prix,
                    'created_at': FieldValue.serverTimestamp(),
                  });
                }
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Service "$nom" ajouté avec succès.')),
                  );
                }
              },
              child: Text('Ajouter', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}
