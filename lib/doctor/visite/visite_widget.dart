import '/components/nav_bar_doctor_widget.dart';
import '/components/header_waves_background.dart';
import '/backend/backend.dart';
import '/backend/slot_counter_service.dart';
import '/doctor/appointment_actions.dart';
import '/flutter_flow/app_i18n.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/index.dart';
import '/auth/role_guard.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'visite_model.dart';
import '/auth/firebase_auth/auth_util.dart';
export 'visite_model.dart';

class VisiteWidget extends StatefulWidget {
  const VisiteWidget({super.key});

  static String routeName = 'Visite';
  static String routePath = '/visite';

  @override
  State<VisiteWidget> createState() => _VisiteWidgetState();
}

class _VisiteWidgetState extends State<VisiteWidget> {
  late VisiteModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  Stream<List<AppointmentsRecord>>? _visiteStream;
  String? _lastLoadedUid;
  String _tab = 'attente'; // 'attente', 'validees', 'historique'

  void _initStreams() {
    final uid = currentUserUid;
    if (uid.isNotEmpty && uid != _lastLoadedUid) {
      _lastLoadedUid = uid;
      _visiteStream = queryAppointmentsRecord(
        queryBuilder: (q) => q.where(Filter.and(
            Filter('consult_mode', isEqualTo: 'domicile'),
            Filter.or(Filter('doctor_id', isEqualTo: uid), Filter('doctor_uid', isEqualTo: uid)))),
      );
    } else if (uid.isEmpty) {
      _lastLoadedUid = null;
      _visiteStream = null;
    }
  }

  void _onLanguageChanged() {
    if (mounted) safeSetState(() {});
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => VisiteModel());
    _initStreams();
    AppI18n.instance.addListener(_onLanguageChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Garde-fou : cet espace est reserve aux comptes médecins.
      await guardRole(context, 'medecin');
    });
  }

  @override
  void dispose() {
    AppI18n.instance.removeListener(_onLanguageChanged);
    _model.dispose();

    super.dispose();
  }

  static String _tabOf(AppointmentsRecord a) {
    if (a.status == 'pending' || a.status == 'rescheduled') return 'attente';
    if (a.status == 'confirmed') return 'validees';
    return 'historique';
  }

  static DateTime? _visitDate(AppointmentsRecord a) {
    // Les anciennes demandes au calendrier ont une mauvaise « appointment_date » : le texte prime.
    final written = SlotCounterService.dateIn(a.day);
    if (written != null) return written;
    final value = a.snapshotData['appointment_date'];
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  Widget _buildVisits(List<AppointmentsRecord> all) {
    final shown = all.where((a) => _tabOf(a) == _tab).toList()
      ..sort((a, b) {
        final da = _visitDate(a) ?? DateTime(2100);
        final db = _visitDate(b) ?? DateTime(2100);
        // Les plus proches d'abord ; dans l'historique, les plus récentes d'abord.
        return _tab == 'historique' ? db.compareTo(da) : da.compareTo(db);
      });
    Widget tab(String key, String label) => ChoiceChip(
          label: Text('$label (${all.where((a) => _tabOf(a) == key).length})'),
          selected: _tab == key,
          onSelected: (_) => safeSetState(() => _tab = key),
        );
    return Column(
      children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          tab('attente', 'En attente'),
          tab('validees', 'Validées'),
          tab('historique', 'Historique'),
        ]),
        const SizedBox(height: 8),
        Expanded(
          child: shown.isEmpty
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.home_work_outlined, size: 56.0, color: FlutterFlowTheme.of(context).secondaryText),
                    const SizedBox(height: 12.0),
                    Text('Aucune visite ici', style: FlutterFlowTheme.of(context).labelMedium),
                  ]),
                )
              : ListView.separated(
                  // Marge basse : la barre de navigation recouvre le bas de la page.
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
                  itemCount: shown.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _buildVisitCard(shown[i]),
                ),
        ),
      ],
    );
  }

  Widget _buildVisitCard(AppointmentsRecord a) {
    final data = a.snapshotData;
    final theme = FlutterFlowTheme.of(context);
    final name = a.patientName.trim().isNotEmpty ? a.patientName : 'Patient';
    final date = _visitDate(a);
    var when = a.day;
    if (date != null && !when.contains('/')) {
      when = '$when ${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    }
    if (a.timeSlot.isNotEmpty) when = '$when • ${a.timeSlot}';
    final now = DateTime.now();
    final late = _tab != 'historique' && date != null && date.isBefore(DateTime(now.year, now.month, now.day));

    final (String status, Color color) = switch (a.status) {
      'pending' => ('En attente', const Color(0xFFE67E22)),
      'rescheduled' => ('Reportée : réponse du patient attendue', const Color(0xFFE67E22)),
      'confirmed' => ('Validée', const Color(0xFF00A884)),
      'completed' => ('Terminée', const Color(0xFF007560)),
      'refused' => ('Refusée', Colors.red),
      'cancelled' => ('Annulée', Colors.grey),
      _ => (a.status, Colors.grey),
    };

    final payment = (data['payment_status'] ?? '').toString();
    final deposit = data['deposit_amount'] ?? 0;
    final address = (data['address'] ?? '').toString();
    final patientUid = (data['patient_uid'] ?? data['patient_id'] ?? '').toString();

    Widget line(IconData icon, String text, [Color? textColor]) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 16, color: textColor ?? theme.secondaryText),
            const SizedBox(width: 6),
            Expanded(child: Text(text, style: GoogleFonts.outfit(fontSize: 12.5, color: textColor ?? theme.primaryText))),
          ]),
        );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.alternate),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text(name, style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold, color: theme.primaryText))),
            const SizedBox(width: 8),
            Flexible(child: Text(status, textAlign: TextAlign.end, style: GoogleFonts.outfit(fontSize: 11.5, fontWeight: FontWeight.bold, color: color))),
          ]),
          line(Icons.today_outlined, when),
          if (late) line(Icons.warning_amber_rounded, 'Date dépassée', Colors.red),
          if (a.appointmentCause.isNotEmpty) line(Icons.info_outline, 'Motif : ${a.appointmentCause}'),
          if (address.isNotEmpty) line(Icons.location_on_outlined, address),
          if (payment == 'deposit_paid_30') line(Icons.check_circle_outline, 'Acompte de $deposit FCFA payé (TEST)', const Color(0xFF00A884)),
          if (payment == 'to_pay_deposit') line(Icons.hourglass_empty, 'Acompte de $deposit FCFA non réglé', const Color(0xFFE67E22)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 6, children: [
            if (a.status == 'pending') ...[
              FilledButton(onPressed: () => acceptAppointment(context, a), child: const Text('Valider')),
              OutlinedButton(
                style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                onPressed: () => refuseAppointment(context, a),
                child: const Text('Refuser'),
              ),
            ],
            if (a.status == 'confirmed')
              FilledButton(onPressed: () => completeAppointment(context, a), child: const Text('Terminer')),
            TextButton.icon(
              icon: const Icon(Icons.folder_shared_outlined, size: 16),
              label: const Text('Dossier'),
              onPressed: () => context.pushNamed(
                DmpWidget.routeName,
                queryParameters: {
                  if (patientUid.isNotEmpty) 'patientUid': patientUid,
                  'patientName': name,
                  'symptoms': a.symptoms.isNotEmpty ? a.symptoms : when,
                },
              ),
            ),
          ]),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _initStreams();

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
                  InkWell(
                    splashColor: Colors.transparent,
                    focusColor: Colors.transparent,
                    hoverColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    onTap: () async {
                      context.safePop();
                    },
                    child: Icon(
                      Icons.arrow_back_ios_new,
                      color: FlutterFlowTheme.of(context).alternate,
                      size: 24.0,
                    ),
                  ),
                  Text(
                    AppI18n.instance.t('doc_home_visits_title'),
                    style: FlutterFlowTheme.of(context).titleLarge.override(
                          font: GoogleFonts.outfit(
                            fontWeight: FontWeight.w500,
                            fontStyle: FlutterFlowTheme.of(context)
                                .titleLarge
                                .fontStyle,
                          ),
                          color: FlutterFlowTheme.of(context).alternate,
                          fontSize: 14.0,
                          letterSpacing: 0.0,
                          fontWeight: FontWeight.w500,
                          fontStyle:
                              FlutterFlowTheme.of(context).titleLarge.fontStyle,
                          lineHeight: 1.4,
                        ),
                  ),
                  const SizedBox(width: 24.0),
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
              Column(
                mainAxisSize: MainAxisSize.max,
                children: [
                  Padding(
                    padding:
                        EdgeInsetsDirectional.fromSTEB(20.0, 14.0, 20.0, 12.0),
                    child: Row(
                      mainAxisSize: MainAxisSize.max,
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 4.0,
                          height: 24.0,
                          decoration: BoxDecoration(
                            color: Color(0xFF007560),
                            borderRadius: BorderRadius.circular(2.0),
                            shape: BoxShape.rectangle,
                          ),
                        ),
                        Text(
                          AppI18n.instance.t('doc_my_visits'),
                          style: FlutterFlowTheme.of(context)
                              .titleLarge
                              .override(
                                font: GoogleFonts.outfit(
                                  fontWeight: FontWeight.bold,
                                  fontStyle: FlutterFlowTheme.of(context)
                                      .titleLarge
                                      .fontStyle,
                                ),
                                color: FlutterFlowTheme.of(context).primaryText,
                                letterSpacing: 0.0,
                                fontWeight: FontWeight.bold,
                                fontStyle: FlutterFlowTheme.of(context)
                                    .titleLarge
                                    .fontStyle,
                                lineHeight: 1.4,
                              ),
                        ),
                      ].divide(SizedBox(width: 8.0)),
                    ),
                  ),
                  Expanded(
                    child: StreamBuilder<List<AppointmentsRecord>>(
                      stream: _visiteStream,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Center(
                            child: Text(
                              AppI18n.instance.t('doc_error_loading_visits'),
                              style: FlutterFlowTheme.of(context).labelMedium,
                            ),
                          );
                        }
                        if (!snapshot.hasData) {
                          return Center(
                            child: CircularProgressIndicator(
                              color: FlutterFlowTheme.of(context).primary,
                            ),
                          );
                        }
                        return _buildVisits(snapshot.data!);
                      },
                    ),
                  ),
                ],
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
  }
}
