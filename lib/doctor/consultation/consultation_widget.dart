import '/components/nav_bar_doctor_widget.dart';
import '/components/header_waves_background.dart';
import '/components/patient_card_widget.dart';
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
import 'consultation_model.dart';
import '/auth/firebase_auth/auth_util.dart';
export 'consultation_model.dart';

class ConsultationWidget extends StatefulWidget {
  const ConsultationWidget({super.key});

  static String routeName = 'Consultation';
  static String routePath = '/consultation';

  @override
  State<ConsultationWidget> createState() => _ConsultationWidgetState();
}

class _ConsultationWidgetState extends State<ConsultationWidget> {
  late ConsultationModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  Stream<QuerySnapshot<Map<String, dynamic>>>? _consultationsStream;
  String? _lastLoadedUid;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  void _initStreams() {
    final uid = currentUserUid;
    if (uid.isNotEmpty && uid != _lastLoadedUid) {
      _lastLoadedUid = uid;
      _consultationsStream = FirebaseFirestore.instance
          .collection('appointments')
          .where(Filter.or(Filter('doctor_id', isEqualTo: currentUserUid), Filter('doctor_uid', isEqualTo: currentUserUid)))
          .snapshots();
    } else if (uid.isEmpty) {
      _lastLoadedUid = null;
      _consultationsStream = null;
    }
  }

  void _onLanguageChanged() {
    if (mounted) safeSetState(() {});
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => ConsultationModel());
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
                    AppI18n.instance.t('doc_remote_consults_title'),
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
              SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(
                          20.0, 14.0, 20.0, 12.0),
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
                            AppI18n.instance.t('doc_my_teleconsults'),
                            style: FlutterFlowTheme.of(context)
                                .titleLarge
                                .override(
                                  font: GoogleFonts.outfit(
                                    fontWeight: FontWeight.bold,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .titleLarge
                                        .fontStyle,
                                  ),
                                  color:
                                      FlutterFlowTheme.of(context).primaryText,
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
                    Padding(
                      padding: EdgeInsets.all(24.0),
                      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: _consultationsStream,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return Center(
                              child: Padding(
                                padding: EdgeInsets.all(24.0),
                                child: CircularProgressIndicator(
                                  color: FlutterFlowTheme.of(context).primary,
                                ),
                              ),
                            );
                          }
                          if (snapshot.hasError) {
                            return Center(
                              child: Padding(
                                padding: EdgeInsets.all(24.0),
                                child: Text(
                                  AppI18n.instance.t('doc_error_loading_consults'),
                                  style: FlutterFlowTheme.of(context).labelMedium,
                                ),
                              ),
                            );
                          }
                          final allDocs = snapshot.data?.docs ?? [];
                          final docs = allDocs.where((doc) {
                            final a = doc.data();
                            final mode = (a['consult_mode'] as String?) ?? '';
                            // Exclure les visites à domicile
                            if (mode == 'domicile') return false;
                            final docId = (a['doctor_id'] as String?) ?? '';
                            final docName = (a['doctor_name'] as String?) ?? '';
                            if (docId.isNotEmpty && currentUserUid.isNotEmpty && docId == currentUserUid) return true;
                            if (docId.isEmpty && docName.isNotEmpty && currentUserDisplayName.isNotEmpty && docName.toLowerCase() == currentUserDisplayName.toLowerCase()) return true;
                            return false;
                          }).toList();

                          final displayedDocs = _searchQuery.isEmpty ? docs : docs.where((doc) {
                              final a = doc.data();
                              final pName = (a['patient_name'] as String? ?? '').toLowerCase();
                              final day = (a['day'] as String? ?? '').toLowerCase();
                              final slot = (a['time_slot'] as String? ?? '').toLowerCase();
                              final type = (a['appointment_type'] as String? ?? '').toLowerCase();
                              return pName.contains(_searchQuery) || day.contains(_searchQuery) || slot.contains(_searchQuery) || type.contains(_searchQuery);
                            }).toList();
                            if (displayedDocs.isEmpty) {
                            return Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 40.0, horizontal: 20.0),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.event_note_outlined, size: 56.0, color: FlutterFlowTheme.of(context).secondaryText),
                                    SizedBox(height: 12.0),
                                    Text(
                                      AppI18n.instance.t('doc_no_pending_consult'),
                                      textAlign: TextAlign.center,
                                      style: FlutterFlowTheme.of(context).titleMedium.override(
                                        font: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                    SizedBox(height: 6.0),
                                    Text(
                                      AppI18n.instance.t('doc_consults_appear_here'),
                                      textAlign: TextAlign.center,
                                      style: FlutterFlowTheme.of(context).labelMedium,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }
                          return ListView(
                            padding: EdgeInsets.zero,
                            primary: false,
                            shrinkWrap: true,
                            scrollDirection: Axis.vertical,
                            children: displayedDocs.map((doc) {
                              final data = doc.data();
                              final patientName = (data['patient_name'] as String?)?.trim().isNotEmpty == true
                                  ? data['patient_name'] as String
                                  : 'Patient';
                              final patientPhoto = (data['patient_photo'] as String?) ?? '';
                              final type = (data['consult_mode'] as String?) ?? (data['appointment_type'] as String?) ?? 'Téléconsultation';
                              final day = (data['day'] as String?) ?? '';
                              final timeSlot = (data['time_slot'] as String?) ?? '';
                              final sympto = day + (timeSlot.isNotEmpty ? ' • ' + timeSlot : '');

                              final patientUid = (data['patient_uid'] as String?) ?? (data['patient_id'] as String?) ?? '';

                              return InkWell(
                                splashColor: Colors.transparent,
                                focusColor: Colors.transparent,
                                hoverColor: Colors.transparent,
                                highlightColor: Colors.transparent,
                                onTap: () async {
                                  context.pushNamed(
                                    DmpWidget.routeName,
                                    queryParameters: {
                                      if (patientUid.isNotEmpty) 'patientUid': patientUid,
                                      'patientName': patientName,
                                      if (patientPhoto.isNotEmpty) 'patientPhoto': patientPhoto,
                                      'symptoms': (data['symptoms'] as String?) ?? sympto,
                                    },
                                  );
                                },
                                child: PatientCardWidget(
                                  photo: patientPhoto,
                                  name: patientName,
                                  sympto: sympto,
                                  type: type,
                                ),
                              );
                            }).toList().divide(SizedBox(height: 14.0)),
                          );
                        },
                      )
                    ),
                  ],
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
  }
}
