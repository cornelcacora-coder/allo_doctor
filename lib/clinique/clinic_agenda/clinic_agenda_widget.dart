import '/components/agenda_card_widget.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/components/header_waves_background.dart';
import '/components/nav_bar_clinic_widget.dart';
import '/components/universal_chat_sheet.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/index.dart';
import '/auth/role_guard.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/clinique/clinic_services_manager.dart';
import '/clinique/service_workspace_page.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'clinic_agenda_model.dart';
export 'clinic_agenda_model.dart';

class ClinicAgendaWidget extends StatefulWidget {
  const ClinicAgendaWidget({super.key});

  static String routeName = 'ClinicAgenda';
  static String routePath = '/clinicAgenda';

  @override
  State<ClinicAgendaWidget> createState() => _ClinicAgendaWidgetState();
}

class _ClinicAgendaWidgetState extends State<ClinicAgendaWidget>
    with TickerProviderStateMixin {
  late ClinicAgendaModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();
  int _agendaTab = 0; // 0 = Mes Rendez-vous, 1 = Pôles & Services

  // ─── Filtre actif: 'semaine' | 'mois' | 'annee' ───
  String _activeFilter = 'semaine';
  int _displayedAgendaCount = 10;

  // Semaine courante : lundi de la semaine
  late DateTime _weekStart;
  bool _seeding = false;

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => ClinicAgendaModel());

    // Calculer le lundi de la semaine courante
    final now = DateTime.now();
    _weekStart = now.subtract(Duration(days: now.weekday - 1));
    _weekStart = DateTime(_weekStart.year, _weekStart.month, _weekStart.day);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      safeSetState(() {});
      await guardRole(context, 'clinique');
    });
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  // ─── Naviguer semaine précédente / suivante ───
  void _prevWeek() => setState(() => _weekStart = _weekStart.subtract(const Duration(days: 7)));
  void _nextWeek() => setState(() => _weekStart = _weekStart.add(const Duration(days: 7)));

  // ─── Filtrer les rendez-vous selon le filtre actif ───
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _filter(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> all) {
    final now = DateTime.now();

    switch (_activeFilter) {
      case 'semaine':
        final weekEnd = _weekStart.add(const Duration(days: 6, hours: 23, minutes: 59, seconds: 59));
        return all.where((doc) {
          final date = _extractDate(doc.data());
          if (date == null) return false;
          return !date.isBefore(_weekStart) && !date.isAfter(weekEnd);
        }).toList()
          ..sort((a, b) => (_extractDate(a.data()) ?? now).compareTo(_extractDate(b.data()) ?? now));

      case 'mois':
        return all.where((doc) {
          final date = _extractDate(doc.data());
          if (date == null) return false;
          return date.year == now.year && date.month == now.month;
        }).toList()
          ..sort((a, b) => (_extractDate(a.data()) ?? now).compareTo(_extractDate(b.data()) ?? now));

      case 'annee':
        return all.where((doc) {
          final date = _extractDate(doc.data());
          if (date == null) return false;
          return date.year == now.year;
        }).toList()
          ..sort((a, b) => (_extractDate(a.data()) ?? now).compareTo(_extractDate(b.data()) ?? now));

      default:
        return all;
    }
  }

  DateTime? _extractDate(Map<String, dynamic> data) {
    final raw = data['appointment_date'] ?? data['created_at'];
    if (raw is Timestamp) return raw.toDate();
    final day = data['day'] as String?;
    if (day != null && day.length >= 10) {
      try {
        final parts = day.substring(0, 10).split('-');
        if (parts.length == 3) {
          return DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
        }
      } catch (_) {}
    }
    return null;
  }

  // ─── Label du filtre courant ───
  String get _filterLabel {
    final now = DateTime.now();
    switch (_activeFilter) {
      case 'semaine':
        final end = _weekStart.add(const Duration(days: 6));
        final sDay = _weekStart.day.toString().padLeft(2, '0');
        final sMon = _weekStart.month.toString().padLeft(2, '0');
        final eDay = end.day.toString().padLeft(2, '0');
        final eMon = end.month.toString().padLeft(2, '0');
        return '$sDay/$sMon – $eDay/$eMon/${end.year}';
      case 'mois':
        final months = ['Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin', 'Juil', 'Août', 'Sep', 'Oct', 'Nov', 'Déc'];
        return '${months[now.month - 1]} ${now.year}';
      case 'annee':
        return 'Année ${now.year}';
      default:
        return '';
    }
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
        bottomNavigationBar: SizedBox(
          height: 85.0,
          child: Padding(
            padding: const EdgeInsets.all(10.0),
            child: wrapWithModel(
              model: _model.navBarClinicModel,
              updateCallback: () => safeSetState(() {}),
              child: NavBarClinicWidget(),
            ),
          ),
        ),
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          flexibleSpace: const HeaderWavesBackground(),
          automaticallyImplyLeading: false,
          title: Text3D(child: Text(
            'Mon Agenda',
            style: FlutterFlowTheme.of(context).titleLarge.override(
                  font: GoogleFonts.outfit(
                    fontWeight: FontWeight.w500,
                    fontStyle:
                        FlutterFlowTheme.of(context).titleLarge.fontStyle,
                  ),
                  color: FlutterFlowTheme.of(context).secondaryBackground,
                  fontSize: 16.0,
                  letterSpacing: 0.0,
                  fontWeight: FontWeight.w500,
                  fontStyle: FlutterFlowTheme.of(context).titleLarge.fontStyle,
                  lineHeight: 1.4,
                ),
          )),
          actions: const [],
          centerTitle: true,
          elevation: 4.0,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ─── ONGLET : Mes Rendez-vous | Pôles & Services ───
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Row(
                    children: [
                      for (final tab in [(0, 'Mes Rendez-vous'), (1, 'Pôles & Services')])
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: tab.$1 == 0 ? 8.0 : 0.0),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => setState(() => _agendaTab = tab.$1),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: _agendaTab == tab.$1 ? const Color(0xFF007560) : Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  tab.$2,
                                  style: GoogleFonts.outfit(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.bold,
                                    color: _agendaTab == tab.$1 ? Colors.white : Colors.grey.shade800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (_agendaTab == 1)
                  _buildAgendaServicesSection(context)
                else ...[
                  // ─── HEADER : titre + filtres ───────────────────────
                  Container(
                    color: FlutterFlowTheme.of(context).primaryBackground,
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Titre
                        Row(
                          children: [
                            Container(
                              width: 4.0,
                              height: 24.0,
                              decoration: BoxDecoration(
                                color: const Color(0xFF007560),
                                borderRadius: BorderRadius.circular(2.0),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Mes Rendez-vous',
                              style: FlutterFlowTheme.of(context)
                                  .titleLarge
                                  .override(
                                    font: GoogleFonts.outfit(
                                        fontWeight: FontWeight.bold),
                                    color: FlutterFlowTheme.of(context).primaryText,
                                    letterSpacing: 0.0,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // ─── Chips de filtre ─────────────────────────
                        Row(
                          children: [
                            _buildFilterChip('semaine', 'Semaine'),
                            const SizedBox(width: 8),
                            _buildFilterChip('mois', 'Mois'),
                            const SizedBox(width: 8),
                            _buildFilterChip('annee', 'Année'),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // ─── Navigation semaine (si filtre = semaine) ─
                        if (_activeFilter == 'semaine')
                          _buildWeekNavigator(),

                        // ─── Label période courante ───────────────────
                        if (_activeFilter != 'semaine')
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              _filterLabel,
                              style: GoogleFonts.outfit(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF007560),
                              ),
                            ),
                          ),

                        const Divider(height: 1, thickness: 1),
                      ],
                    ),
                  ),

                  // ─── LISTE DES RDV ────────────────────────────────
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance
                          .collection('appointments')
                          .where(Filter.or(Filter('clinic_id', isEqualTo: currentUserUid), Filter('clinic_uid', isEqualTo: currentUserUid)))
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: Color(0xFF007560),
                            ),
                          );
                        }

                        final allDocs = snapshot.data?.docs.where((doc) {
                              final data = doc.data();
                              final clinicId = (data['clinic_uid'] as String?) ?? (data['clinic_id'] as String?);
                              final doctorId = data['doctor_uid'] as String?;
                              return (clinicId != null && clinicId == currentUserUid) ||
                                  (doctorId != null && doctorId == currentUserUid);
                            }).toList() ??
                            [];

                        final filtered = _filter(allDocs);

                        if (filtered.isEmpty) {
                          return _buildEmptyState();
                        }

                        final paginated = filtered.take(_displayedAgendaCount).toList();

                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ListView3D.separated(
                              padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 16.0),
                              primary: false,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: paginated.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 12.0),
                              itemBuilder: (context, index) {
                                final data = paginated[index].data();
                                final patientName =
                                    (data['patient_name'] as String?)?.trim().isNotEmpty == true
                                        ? data['patient_name'] as String
                                        : ((data['userName'] as String?) ?? 'Patient');
                                final patientUid = (data['patient_uid'] as String?) ??
                                    (data['patient_id'] as String?) ??
                                    paginated[index].id;
                                final patientPhoto = (data['patient_photo'] as String?) ??
                                    (data['photo_url'] as String?);
                                final sympto = (data['symptoms'] as String?) ??
                                    (data['motif'] as String?) ??
                                    'Consultation';
                                final type = (data['consult_mode'] as String?) ??
                                    (data['appointment_type'] as String?) ??
                                    'Clinique';
                                final aptTime = _extractDate(data) ?? DateTime.now();

                                return AgendaCardWidget(
                                  patientName: patientName,
                                  photo: patientPhoto,
                                  time: aptTime,
                                  sympto: sympto,
                                  type: type,
                                  onClick: () async {
                                    _showAppointmentOptions(
                                      context,
                                      patientUid: patientUid,
                                      patientName: patientName,
                                      patientPhoto: patientPhoto,
                                      sympto: sympto,
                                    );
                                  },
                                );
                              },
                            ),
                            if (filtered.length > _displayedAgendaCount)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 14.0),
                                child: Center(
                                  child: OutlinedButton3D.icon(
                                    onPressed: () => setState(() => _displayedAgendaCount += 10),
                                    icon: const Icon(Icons.expand_more_rounded, color: Color(0xFF007560)),
                                    label: Text(
                                      'Voir plus (${filtered.length - _displayedAgendaCount} restant(s))',
                                      style: GoogleFonts.outfit(
                                        color: const Color(0xFF007560),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(color: Color(0xFF007560)),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                ],
                const SizedBox(height: 16.0),
                ],
              ),
            ),
        ),
      ),
    );
  }

  Widget _buildAgendaServicesSection(BuildContext context) {
    final uid = currentUserUid;
    if (uid.isEmpty) return const SizedBox.shrink();
    final clinicName = currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Clinique';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4.0,
                height: 20.0,
                decoration: BoxDecoration(
                  color: const Color(0xFF007560),
                  borderRadius: BorderRadius.circular(2.0),
                ),
              ),
              const SizedBox(width: 8.0),
              Expanded(
                child: Text(
                  'PÔLES & SERVICES DE L\'ÉTABLISSEMENT',
                  style: GoogleFonts.outfit(
                    fontSize: 14.0,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF007560),
                  ),
                ),
              ),
              TextButton3D.icon(
                onPressed: () => showServiceEditor(context, clinicId: uid),
                icon: const Icon(Icons.add_rounded, size: 18, color: Color(0xFF007560)),
                label: Text('Ajouter',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: const Color(0xFF007560))),
              ),
            ],
          ),
          const SizedBox(height: 8.0),
          SizedBox(
            height: 240.0,
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('clinics')
                  .doc(uid)
                  .collection('services')
                  .orderBy('name')
                  .snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final docs = snap.data!.docs;
                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Aucun service pour l\'instant',
                          style: GoogleFonts.outfit(fontSize: 14.0, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Créez vos services avant d\'inscrire le personnel et d\'admettre des patients.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(fontSize: 12.5, color: Colors.grey.shade600),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            ElevatedButton3D.icon(
                              onPressed: () => showServiceEditor(context, clinicId: uid),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Ajouter un service'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF007560),
                                foregroundColor: Colors.white,
                              ),
                            ),
                            OutlinedButton3D.icon(
                              onPressed: () => confirmApplySuggestedServices(context, uid),
                              icon: const Icon(Icons.playlist_add_rounded, size: 18),
                              label: const Text('Utiliser la liste suggérée'),
                              style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF007560)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }
                return ListView3D.separated(
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8.0),
                  itemBuilder: (context, i) {
                    final sDoc = docs[i];
                    final sData = sDoc.data();
                    final sName = (sData['name'] is String ? sData['name'] as String : sData['name']?.toString() ?? 'Service');
                    return InkWell(
                      borderRadius: BorderRadius.circular(12.0),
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
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12.0),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.medical_services_rounded, color: Color(0xFF007560), size: 20.0),
                            const SizedBox(width: 12.0),
                            Expanded(
                              child: Text(
                                sName,
                                style: GoogleFonts.outfit(fontSize: 14.0, fontWeight: FontWeight.w600),
                              ),
                            ),
                            PopupMenuButton<String>(
                              tooltip: 'Gérer le service',
                              icon: const Icon(Icons.more_vert_rounded, color: Colors.grey),
                              onSelected: (action) {
                                if (action == 'rename') {
                                  showServiceEditor(context, clinicId: uid, serviceId: sDoc.id, initialName: sName);
                                } else if (action == 'delete') {
                                  confirmDeleteService(context, clinicId: uid, serviceId: sDoc.id, serviceName: sName);
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'rename', child: Text('Renommer')),
                                PopupMenuItem(value: 'delete', child: Text('Supprimer')),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ─── Bottom sheet options au clic sur un RDV ─────────────────────────────
  void _showAppointmentOptions(
    BuildContext context, {
    required String patientUid,
    required String patientName,
    String? patientPhoto,
    required String sympto,
  }) {
    showModalBottomSheet3D(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: FlutterFlowTheme.of(context).primaryBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Poignée
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD0D5DD),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            // En-tête patient
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: const Color(0xFF007560).withOpacity(0.12),
                  backgroundImage: (patientPhoto != null && patientPhoto.isNotEmpty)
                      ? NetworkImage(patientPhoto)
                      : null,
                  child: (patientPhoto == null || patientPhoto.isEmpty)
                      ? Text(
                          patientName.isNotEmpty ? patientName[0].toUpperCase() : 'P',
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF007560),
                            fontSize: 18,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        patientName,
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: FlutterFlowTheme.of(context).primaryText,
                        ),
                      ),
                      Text(
                        sympto,
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          color: FlutterFlowTheme.of(context).secondaryText,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Divider(height: 1),
            const SizedBox(height: 8),
            // Option 1 : Dossier patient (DMP)
            ListTile(
              onTap: () {
                Navigator.pop(context);
                context.pushNamed(
                  ClinicDMPWidget.routeName,
                  queryParameters: {
                    if (patientUid.isNotEmpty) 'patientUid': patientUid,
                    'patientName': patientName,
                    if (patientPhoto != null && patientPhoto.isNotEmpty)
                      'patientPhoto': patientPhoto,
                    'symptoms': sympto,
                  },
                );
              },
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF007560).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.folder_shared_rounded, color: Color(0xFF007560), size: 22),
              ),
              title: Text(
                'Dossier patient',
                style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 15),
              ),
              subtitle: Text(
                'Voir le dossier médical complet',
                style: GoogleFonts.outfit(fontSize: 12, color: FlutterFlowTheme.of(context).secondaryText),
              ),
              trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF007560)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            ),
            // Option 2 : Messagerie
            ListTile(
              onTap: () {
                Navigator.pop(context);
                showModalBottomSheet3D(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => UniversalChatSheet(
                    otherUserId: patientUid,
                    otherUserName: patientName,
                    otherUserRole: 'patient',
                    otherUserAvatar: patientPhoto,
                  ),
                );
              },
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F8A7E).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.chat_rounded, color: Color(0xFF0F8A7E), size: 22),
              ),
              title: Text(
                'Messagerie',
                style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 15),
              ),
              subtitle: Text(
                'Envoyer un message au patient',
                style: GoogleFonts.outfit(fontSize: 12, color: FlutterFlowTheme.of(context).secondaryText),
              ),
              trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF0F8A7E)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Widget chip de filtre ────────────────────────────────────────────────
  Widget _buildFilterChip(String value, String label) {
    final isActive = _activeFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _activeFilter = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF007560) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? const Color(0xFF007560) : const Color(0xFFD0D5DD),
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isActive ? Colors.white : FlutterFlowTheme.of(context).secondaryText,
          ),
        ),
      ),
    );
  }

  // ─── Navigateur semaine (← Semaine du ... →) ─────────────────────────────
  Widget _buildWeekNavigator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton3D(
            onPressed: _prevWeek,
            icon: const Icon(Icons.chevron_left_rounded, size: 22),
            color: const Color(0xFF007560),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          Text(
            _filterLabel,
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF007560),
            ),
          ),
          IconButton3D(
            onPressed: _nextWeek,
            icon: const Icon(Icons.chevron_right_rounded, size: 22),
            color: const Color(0xFF007560),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  // ─── État vide ────────────────────────────────────────────────────────────
  Widget _buildEmptyState() {
    final messages = {
      'semaine': 'Aucun rendez-vous cette semaine',
      'mois': 'Aucun rendez-vous ce mois',
      'annee': 'Aucun rendez-vous cette année',
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.event_busy_outlined, size: 56, color: FlutterFlowTheme.of(context).secondaryText),
            const SizedBox(height: 14),
            Text(
              messages[_activeFilter] ?? 'Aucun rendez-vous',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 16,
                color: FlutterFlowTheme.of(context).secondaryText,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton3D.icon(
              onPressed: _seeding ? null : _seedTestData,
              icon: _seeding
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.auto_fix_high_rounded, size: 18),
              label: Text(
                _seeding ? 'Génération en cours...' : 'Générer données de test (Semaine/Mois/Année)',
                style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF007560),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Génération de données de test (Clinique, Médecin, Banque de sang) ────
  Future<void> _seedTestData() async {
    if (_seeding) return;
    setState(() => _seeding = true);

    try {
      final clinicUid = currentUserUid.isNotEmpty ? currentUserUid : 'hIG41S6At8XpZ0ejOZF8Ah3gvGL2';
      final doctorUid = 'tIKzZpepmiX1TpfS83KaLlcpKm53'; // OKOMBI Béni
      final firestore = FirebaseFirestore.instance;

      final now = DateTime.now();
      final monday = now.subtract(Duration(days: now.weekday - 1));

      final testDates = [
        // Cette semaine
        DateTime(monday.year, monday.month, monday.day, 9, 0),
        DateTime(monday.year, monday.month, monday.day, 14, 30),
        DateTime(monday.year, monday.month, monday.day + 1, 10, 15),
        DateTime(monday.year, monday.month, monday.day + 2, 11, 0),
        DateTime(monday.year, monday.month, monday.day + 3, 16, 0),
        DateTime(monday.year, monday.month, monday.day + 4, 8, 30),
        // Semaine passée
        DateTime(monday.year, monday.month, monday.day - 4, 10, 0),
        DateTime(monday.year, monday.month, monday.day - 6, 15, 0),
        // Ce mois (hors semaine courante)
        DateTime(now.year, now.month, (now.day > 10 ? 2 : 25), 11, 30),
        DateTime(now.year, now.month, (now.day > 15 ? 4 : 27), 14, 0),
        // Mois passés de l'année
        DateTime(now.year, (now.month > 2 ? now.month - 2 : 1), 15, 9, 0),
        DateTime(now.year, (now.month > 1 ? now.month - 1 : 1), 20, 10, 30),
      ];

      final testPatients = [
        {'name': 'Amadou Diallo', 'id': 'pat_amadou_01', 'motif': 'Consultation générale', 'mode': 'Clinique'},
        {'name': 'Fatima Koné', 'id': 'pat_fatima_02', 'motif': 'Suivi diabète & tension', 'mode': 'Téléconsultation'},
        {'name': 'Jean-Marc Bah', 'id': 'pat_jeanmarc_03', 'motif': 'Bilan sanguin complet', 'mode': 'Clinique'},
        {'name': 'Mariama Sow', 'id': 'pat_mariama_04', 'motif': 'Contrôle pédiatrique', 'mode': 'Domicile'},
        {'name': 'Ibrahim Camara', 'id': 'pat_ibrahim_05', 'motif': 'Douleurs articulaires', 'mode': 'Clinique'},
        {'name': 'Aïcha Traoré', 'id': 'pat_aicha_06', 'motif': 'Renouvellement ordonnance', 'mode': 'Téléconsultation'},
      ];

      final batch = firestore.batch();

      // 1. Rendez-vous pour la clinique et médecin
      for (int i = 0; i < testDates.length; i++) {
        final date = testDates[i];
        final p = testPatients[i % testPatients.length];
        final dayStr = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
        final docRef = firestore.collection('appointments').doc();

        batch.set(docRef, {
          'clinic_uid': clinicUid,
          'doctor_uid': (i % 2 == 0) ? doctorUid : clinicUid,
          'patient_uid': p['id'],
          'patient_name': p['name'],
          'userName': p['name'],
          'symptoms': p['motif'],
          'motif': p['motif'],
          'appointment_cause': p['motif'],
          'consult_mode': p['mode'],
          'appointment_type': p['mode'],
          'status': date.isBefore(now) ? 'confirmed' : 'pending',
          'appointment_date': Timestamp.fromDate(date),
          'date_time': Timestamp.fromDate(date),
          'created_at': Timestamp.fromDate(date),
          'day': dayStr,
          'is_test_data': true,
        });
      }

      // 2. Initialiser Banque de Sang si vide
      final bBankSnap = await firestore.collection('blood_banks').limit(1).get();
      if (bBankSnap.docs.isEmpty) {
        final bRef1 = firestore.collection('blood_banks').doc('cnts_brazzaville');
        batch.set(bRef1, {
          'name': 'Centre National de Transfusion Sanguine (CNTS)',
          'location': 'Brazzaville, Centre-ville',
          'address': 'Brazzaville, Centre-ville',
          'phone': '+242 06 555 1234',
          'status': 'actif',
          'is_open': true,
          'groups': ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'],
          'blood_groups': ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'],
          'stock': {'A+': 18, 'A-': 5, 'B+': 12, 'B-': 3, 'O+': 28, 'O-': 8, 'AB+': 4, 'AB-': 2},
          'inventory': {'A+': 18, 'A-': 5, 'B+': 12, 'B-': 3, 'O+': 28, 'O-': 8, 'AB+': 4, 'AB-': 2},
          'created_at': Timestamp.now(),
        });

        final bRef2 = firestore.collection('blood_banks').doc('talangai_blood');
        batch.set(bRef2, {
          'name': 'Banque de Sang Hôpital de Talangaï',
          'location': 'Talangaï, Brazzaville',
          'address': 'Talangaï, Brazzaville',
          'phone': '+242 05 600 7890',
          'status': 'actif',
          'is_open': true,
          'groups': ['A+', 'B+', 'O+', 'O-'],
          'blood_groups': ['A+', 'B+', 'O+', 'O-'],
          'stock': {'A+': 10, 'B+': 7, 'O+': 15, 'O-': 4},
          'inventory': {'A+': 10, 'B+': 7, 'O+': 15, 'O-': 4},
          'created_at': Timestamp.now(),
        });
      }

      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✅ 12 rendez-vous (Semaine, Mois, Année) + Banques de sang créés avec succès !',
              style: GoogleFonts.outfit(),
            ),
            backgroundColor: const Color(0xFF007560),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e', style: GoogleFonts.outfit()),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _seeding = false);
    }
  }
}
