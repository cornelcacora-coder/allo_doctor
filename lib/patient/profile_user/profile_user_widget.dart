// Profile User page – redesigné et entièrement localisé
import '/auth/firebase_auth/auth_util.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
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
            final fsClinic = ((data['feeClinic'] ?? data['feeCabinet'])?.toString().trim() ?? '');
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
              final pClinic = (pData['feeClinic'] ?? pData['feeCabinet'])?.toString().trim() ?? '';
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fee = (String? v) => (v != null && v.isNotEmpty) ? v : '';
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: isDark ? FlutterFlowTheme.of(context).primaryBackground : const Color(0xFFF2FAFA),
        body: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 110),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHero(context),
              const SizedBox(height: 8),
              if (!_isDoctor && !_isPharmacy && !_isClinic && !_isLivreurRole)
                const ActiveCareEpisodesSection(),
              if (_isDoctor) ...[
                const DoctorProfileSectionsWidget(),
                _section(
                  context,
                  title: AppI18n.instance.t('doc_fees_title'),
                  onEdit: () => _showEditDoctorFeesDialog(context),
                  child: Row(
                    children: [
                      _feeTile(context, Icons.videocam_rounded, 'Téléconsult.', fee(_model.feeTeleconsult)),
                      const SizedBox(width: 8),
                      _feeTile(context, Icons.home_rounded, 'Domicile', fee(_model.feeHome)),
                      const SizedBox(width: 8),
                      _feeTile(context, Icons.local_hospital_rounded, 'Cabinet', fee(_model.feeClinic)),
                    ],
                  ),
                ),
                _section(
                  context,
                  title: AppI18n.instance.t('doc_slots_avail'),
                  onEdit: () => _showEditDoctorScheduleDialog(context),
                  child: Row(
                    children: [
                      _iconBubble(Icons.calendar_month_rounded),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          (_model.slots != null && _model.slots!.isNotEmpty) ? _model.slots! : '8h - 14h',
                          style: GoogleFonts.outfit(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: FlutterFlowTheme.of(context).primaryText),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_isPharmacy || _isClinic)
                _section(
                  context,
                  child: Row(
                    children: [
                      _iconBubble(_model.isPharmacyAvailable ? Icons.storefront_rounded : Icons.store_mall_directory_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Disponibilité',
                                style: GoogleFonts.outfit(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    color: FlutterFlowTheme.of(context).primaryText)),
                            Text(
                              _model.isPharmacyAvailable ? 'Actuellement disponible' : 'Actuellement indisponible',
                              style: GoogleFonts.outfit(
                                  fontSize: 12.5,
                                  color: _model.isPharmacyAvailable
                                      ? const Color(0xFF0F8A7E)
                                      : FlutterFlowTheme.of(context).secondaryText),
                            ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: _model.isPharmacyAvailable,
                        onChanged: (newValue) async {
                          safeSetState(() => _model.isPharmacyAvailable = newValue);
                          if (currentUserUid.isNotEmpty) {
                            try {
                              await FirebaseFirestore.instance.collection('users').doc(currentUserUid).set({
                                'is_open': newValue,
                                'is_available': newValue,
                              }, SetOptions(merge: true));
                              await FirebaseFirestore.instance.collection('pharmacies').doc(currentUserUid).set({
                                'is_open': newValue,
                                'is_available': newValue,
                                'is_guard': newValue,
                              }, SetOptions(merge: true));
                            } catch (_) {}
                          }
                        },
                      ),
                    ],
                  ),
                ),
              _section(
                context,
                title: 'Mon espace',
                padded: false,
                child: Column(
                  children: [
                    _menuTile(
                      context,
                      Icons.menu_book_rounded,
                      AppI18n.instance.t('doc_journal_title'),
                      _isDoctor
                          ? AppI18n.instance.t('doc_journal_sub_doctor')
                          : _isPharmacy
                              ? AppI18n.instance.t('doc_journal_sub_pharma')
                              : _isClinic
                                  ? 'Suivi des patients et dossiers cliniques'
                                  : AppI18n.instance.t('doc_journal_sub_patient'),
                      () {
                        if (_isDoctor) {
                          context.pushNamed('DoctorJournal');
                        } else if (_isPharmacy) {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const PharmacyJournalWidget()));
                        } else if (_isClinic) {
                          context.pushNamed('ClinicPatients');
                        } else {
                          context.pushNamed('PatientDocuments');
                        }
                      },
                    ),
                    if (_isClinic) ...[
                      _menuTile(context, Icons.groups_rounded, 'Équipe du personnel',
                          'Gérer toute l\'équipe, inviter et assigner les rôles',
                          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ClinicTeamPage()))),
                      _menuTile(context, Icons.bed_rounded, 'Gestion des lits & chambres',
                          'Suivre les lits libres, occupés et en nettoyage',
                          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ClinicBedsPage()))),
                      _menuTile(context, Icons.bloodtype_rounded, 'Banque de sang',
                          'Gérer vos stocks par groupe sanguin et demandes',
                          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ClinicBloodBankPage()))),
                      _menuTile(context, Icons.add_circle_rounded, 'Nouveau service ou examen',
                          'Définir les prestations et tarifs de votre établissement',
                          () => _showAddServiceDialog(context)),
                    ],
                    _menuTile(context, Icons.edit_rounded, AppI18n.instance.t('edit_profile'), null, () async {
                      await context.pushNamed(
                        ProfileEditWidget.routeName,
                        queryParameters: {
                          'role': serializeParam(_model.role, ParamType.String),
                        }.withoutNulls,
                      );
                      await _loadUserRole();
                    }, last: true),
                  ],
                ),
              ),
              _section(
                context,
                title: 'Paramètres',
                padded: false,
                child: Column(
                  children: [
                    _menuTile(context, Icons.translate_rounded, AppI18n.instance.t('lang_display'), null,
                        () async => await _showLanguageAndDisplaySheet(context)),
                    _menuTile(context, Icons.lock_rounded, AppI18n.instance.t('privacy_security'), null,
                        () async => await _showPrivacySecuritySheet(context)),
                    _menuTile(context, Icons.help_rounded, AppI18n.instance.t('help_support'), null,
                        () async => await _showHelpSupportSheet(context),
                        last: true),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: OutlinedButton3D.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFE53935),
                    side: const BorderSide(color: Color(0x55E53935)),
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  icon: const Icon(Icons.logout_rounded),
                  label: Text(AppI18n.instance.t('logout'),
                      style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 15)),
                  onPressed: () async {
                    await FirebaseAuth.instance.signOut();
                    if (context.mounted) context.goNamed(WelcomeWidget.routeName);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── En-tête : vagues vertes + photo, nom, rôle ─────────────────────────
  String get _roleDisplay {
    if (_isDoctor) return 'Médecin';
    if (_isPharmacy) return 'Pharmacien';
    if (_isClinic) return 'Établissement';
    if (_isLivreurRole) return 'Livreur';
    return 'Patient';
  }

  Widget _buildHero(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      child: Stack(
        children: [
          const Positioned.fill(child: HeaderWavesBackground()),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 16, 26),
              child: Column(
                children: [
                  Row(
                    children: [
                      if (Navigator.of(context).canPop())
                        IconButton3D(
                          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                          onPressed: () => context.safePop(),
                        )
                      else
                        const SizedBox(width: 12),
                      Text(AppI18n.instance.t('profile'),
                          style: GoogleFonts.outfit(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutBack,
                    builder: (context, t, child) => Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.002)
                        ..rotateY((1 - t) * 1.2)
                        ..scaleByDouble(0.6 + 0.4 * t, 0.6 + 0.4 * t, 1, 1),
                      child: Opacity(opacity: t.clamp(0.0, 1.0), child: child),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 18, offset: Offset(0, 8))],
                      ),
                      child: ClipOval(
                        child: AvatarImageWidget(
                          imageUrl: _model.photoUrlOrEmpty,
                          width: 92,
                          height: 92,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text3D(child: Text(
                    _model.displayNameOrEmpty,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                  )),
                  if ((_model.email ?? '').isNotEmpty)
                    Text(_model.email!,
                        style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.85), fontSize: 13)),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.verified_rounded, color: Color(0xFF10E891), size: 15),
                      const SizedBox(width: 5),
                      Text(_roleDisplay,
                          style: GoogleFonts.outfit(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(BuildContext context,
      {String? title, VoidCallback? onEdit, required Widget child, bool padded = true}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(title.toUpperCase(),
                        style: GoogleFonts.outfit(
                            fontSize: 12,
                            letterSpacing: 0.8,
                            fontWeight: FontWeight.w700,
                            color: FlutterFlowTheme.of(context).secondaryText)),
                  ),
                  if (onEdit != null)
                    InkWell(
                      onTap: onEdit,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        child: Row(children: [
                          const Icon(Icons.edit_rounded, size: 14, color: Color(0xFF0F8A7E)),
                          const SizedBox(width: 4),
                          Text('Modifier',
                              style: GoogleFonts.outfit(
                                  fontSize: 12.5, fontWeight: FontWeight.w700, color: const Color(0xFF0F8A7E))),
                        ]),
                      ),
                    ),
                ],
              ),
            ),
          Card3D(child: Container(
            width: double.infinity,
            padding: padded ? const EdgeInsets.all(14) : EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: FlutterFlowTheme.of(context).secondaryBackground,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE3EFEA)),
              boxShadow: const [BoxShadow(color: Color(0x0D0D2B1F), blurRadius: 14, offset: Offset(0, 5))],
            ),
            child: child,
          )),
        ],
      ),
    );
  }

  Widget _iconBubble(IconData icon) => Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF139687), Color(0xFF0F8A7E)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      );

  Widget _feeTile(BuildContext context, IconData icon, String label, String amount) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFE9F8EF),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, color: const Color(0xFF0F8A7E), size: 22),
            const SizedBox(height: 6),
            Text(amount.isEmpty ? 'À définir' : '$amount F',
                style: GoogleFonts.outfit(fontWeight: FontWeight.w800, fontSize: 15, color: const Color(0xFF0D2B1F))),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(fontSize: 11.5, color: const Color(0xFF56605B))),
          ],
        ),
      ),
    );
  }

  Widget _menuTile(BuildContext context, IconData icon, String title, String? subtitle, VoidCallback onTap,
      {bool last = false}) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                _iconBubble(icon),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: GoogleFonts.outfit(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                              color: FlutterFlowTheme.of(context).primaryText)),
                      if (subtitle != null)
                        Text(subtitle,
                            maxLines: 2,
                            style: GoogleFonts.outfit(
                                fontSize: 12, color: FlutterFlowTheme.of(context).secondaryText)),
                    ],
                  ),
                ),
                Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(color: Color(0xFFE9F8EF), shape: BoxShape.circle),
                  child: const Icon(Icons.chevron_right_rounded, color: Color(0xFF0F8A7E), size: 20),
                ),
              ],
            ),
          ),
        ),
        if (!last) const Divider(height: 1, indent: 66),
      ],
    );
  }

  Future<void> _showLanguageAndDisplaySheet(BuildContext context) async {
    await showModalBottomSheet3D(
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
    await showModalBottomSheet3D(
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
    await showModalBottomSheet3D(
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
                  child: TextButton3D(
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
                    Text(
                      AppI18n.instance.t('doc_fees_title'),
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: FlutterFlowTheme.of(ctx).primaryText,
                      ),
                    ),
                    IconButton3D(
                      icon: Icon(Icons.close,
                          color: FlutterFlowTheme.of(ctx).secondaryText),
                      onPressed: () => Navigator.pop(modalCtx),
                    ),
                  ],
                ),
                const Divider(height: 20),
                Field3D(child: TextField(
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
                )),
                const SizedBox(height: 14),
                Field3D(child: TextField(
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
                )),
                const SizedBox(height: 14),
                Field3D(child: TextField(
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
                )),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton3D.icon(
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
                                'feeCabinet': newClinic,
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
    Future.delayed(const Duration(seconds: 1), feeTeleconsultController.dispose); // après la fermeture
    Future.delayed(const Duration(seconds: 1), feeHomeController.dispose); // après la fermeture
    Future.delayed(const Duration(seconds: 1), feeClinicController.dispose); // après la fermeture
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
                    Text(
                      AppI18n.instance.t('doc_slots_avail'),
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: FlutterFlowTheme.of(ctx).primaryText,
                      ),
                    ),
                    IconButton3D(
                      icon: Icon(Icons.close,
                          color: FlutterFlowTheme.of(ctx).secondaryText),
                      onPressed: () => Navigator.pop(modalCtx),
                    ),
                  ],
                ),
                const Divider(height: 20),
                Field3D(child: TextField(
                  controller: slotsController,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.calendar_month_rounded,
                        color: Color(0xFF0F8A7E)),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                )),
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
                  child: ElevatedButton3D.icon(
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
    Future.delayed(const Duration(seconds: 1), slotsController.dispose); // après la fermeture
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

    await showDialog3D(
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
                Field3D(child: TextField(
                  controller: nomCtrl,
                  decoration: InputDecoration(
                    labelText: 'Nom du service / examen',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    prefixIcon: const Icon(Icons.medical_services_outlined),
                  ),
                )),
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
                Field3D(child: TextField(
                  controller: prixCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Tarif (FCFA)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    prefixIcon: const Icon(Icons.payments_outlined),
                    suffixText: 'FCFA',
                  ),
                )),
              ],
            ),
          ),
          actions: [
            TextButton3D(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey)),
            ),
            ElevatedButton3D(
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
