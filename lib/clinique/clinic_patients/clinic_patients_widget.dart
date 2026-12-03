import '/components/patient_card_widget.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/components/header_waves_background.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import '/auth/role_guard.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/clinique/clinic_beds_page.dart';
import '/components/admission_dialog_helper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'clinic_patients_model.dart';
export 'clinic_patients_model.dart';

class ClinicPatientsWidget extends StatefulWidget {
  const ClinicPatientsWidget({super.key});

  static String routeName = 'ClinicPatients';
  static String routePath = '/clinicPatients';

  @override
  State<ClinicPatientsWidget> createState() => _ClinicPatientsWidgetState();
}

class _ClinicPatientsWidgetState extends State<ClinicPatientsWidget> {
  late ClinicPatientsModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();
  String _searchQuery = '';
  int _displayedCount = 10;

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => ClinicPatientsModel());

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      safeSetState(() {});
      // Garde-fou : cet espace est reserve aux comptes cliniques.
      await guardRole(context, 'clinique');
    });
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  Future<void> _showClinicAdmitDialog() async {
    await AdmissionDialogHelper.show(
      context: context,
      clinicId: currentUserUid,
      clinicName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Établissement',
      defaultServiceName: 'Accueil & Admissions',
      isUrgenceDefault: false,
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
                      color: FlutterFlowTheme.of(context).secondaryBackground,
                      size: 24.0,
                    ),
                  ),
                  Text(
                    'Mes Patients',
                    style: FlutterFlowTheme.of(context).titleLarge.override(
                          font: GoogleFonts.outfit(
                            fontWeight: FontWeight.w500,
                            fontStyle: FlutterFlowTheme.of(context)
                                .titleLarge
                                .fontStyle,
                          ),
                          color:
                              FlutterFlowTheme.of(context).secondaryBackground,
                          fontSize: 14.0,
                          letterSpacing: 0.0,
                          fontWeight: FontWeight.w500,
                          fontStyle:
                              FlutterFlowTheme.of(context).titleLarge.fontStyle,
                          lineHeight: 1.4,
                        ),
                  ),
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ClinicBedsPage()),
                      );
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.bed_outlined, color: Colors.white, size: 16),
                          const SizedBox(width: 4),
                          Text('Lits', style: GoogleFonts.outfit(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ].divide(const SizedBox(height: 10.0)),
          ),
          actions: [],
          centerTitle: false,
          elevation: 4.0,
        ),
        body: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.max,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20.0, 14.0, 20.0, 12.0),
                child: Row(
                  mainAxisSize: MainAxisSize.max,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 4.0,
                          height: 24.0,
                          decoration: BoxDecoration(
                            color: const Color(0xFF007560),
                            borderRadius: BorderRadius.circular(2.0),
                            shape: BoxShape.rectangle,
                          ),
                        ),
                        const SizedBox(width: 8.0),
                        Text(
                          'Mes Consultations',
                          style: FlutterFlowTheme.of(context).titleLarge.override(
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
                      ],
                    ),
                    ElevatedButton3D.icon(
                      onPressed: _showClinicAdmitDialog,
                      icon: const Icon(Icons.person_add_alt_1_rounded, size: 16, color: Colors.white),
                      label: Text('Admettre',
                          style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF007560),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ],
                ),
              ),
              // ─── PATIENTS ACTIFS PAR SERVICE (ÉPISODES) ───
              if (currentUserUid.isNotEmpty)
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('care_episodes')
                      .where('clinic_id', isEqualTo: currentUserUid)
                      .where('status', isEqualTo: 'active')
                      .snapshots(),
                  builder: (context, epSnap) {
                    final eps = epSnap.data?.docs ?? [];
                    if (eps.isEmpty) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Prises en charge actives (${eps.length})',
                            style: GoogleFonts.outfit(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF007560),
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...eps.map((doc) {
                            final d = doc.data();
                            final pName = (d['patient_name'] as String?) ?? 'Patient';
                            final pUid = (d['patient_uid'] as String?) ?? '';
                            final svcName = (d['current_service_name'] as String?) ?? 'Service';
                            final motif = (d['motif'] as String?) ?? '';
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFDCEEE6)),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(pName, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14)),
                                        Text(
                                          '📍 $svcName${motif.isNotEmpty ? ' · $motif' : ''}',
                                          style: GoogleFonts.outfit(fontSize: 12, color: const Color(0xFF007560)),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton3D(
                                    tooltip: 'Ouvrir dossier',
                                    icon: const Icon(Icons.folder_shared_outlined, color: Color(0xFF007560)),
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => ClinicDMPWidget(
                                            patientUid: pUid,
                                            patientName: pName,
                                            symptoms: motif,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    );
                  },
                ),
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('appointments')
                      .where(Filter.or(Filter('clinic_id', isEqualTo: currentUserUid), Filter('clinic_uid', isEqualTo: currentUserUid)))
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32.0),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }
                    final docs = snapshot.data?.docs.where((doc) {
                      final data = doc.data();
                      final clinicId = data['clinic_uid'] as String?;
                      final doctorId = data['doctor_uid'] as String?;
                      return (clinicId != null && clinicId == currentUserUid) ||
                          (doctorId != null && doctorId == currentUserUid);
                    }).toList() ?? [];
                    final displayedDocs = _searchQuery.isEmpty ? docs : docs.where((doc) {
                      final data = doc.data();
                      final pName = (data['patient_name'] as String? ?? '').toLowerCase();
                      final day = (data['day'] as String? ?? '').toLowerCase();
                      final timeSlot = (data['time_slot'] as String? ?? '').toLowerCase();
                      return pName.contains(_searchQuery) || day.contains(_searchQuery) || timeSlot.contains(_searchQuery);
                    }).toList();

                    if (displayedDocs.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32.0),
                          child: Column(
                            children: [
                              Icon(
                                Icons.people_outline,
                                size: 48,
                                color: FlutterFlowTheme.of(context).secondaryText,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Aucun patient trouvé',
                                style: FlutterFlowTheme.of(context).bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final paginatedDocs = displayedDocs.take(_displayedCount).toList();

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListView3D.separated(
                          padding: EdgeInsets.zero,
                          primary: false,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: paginatedDocs.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 14.0),
                          itemBuilder: (context, index) {
                            final data = paginatedDocs[index].data();
                            final patientName = (data['patient_name'] as String?)?.trim().isNotEmpty == true
                                ? data['patient_name'] as String
                                : ((data['userName'] as String?) ?? 'Patient');
                            final patientPhoto = (data['patient_photo'] as String?) ??
                                (data['photoUrl'] as String?) ??
                                (data['photo_url'] as String?) ??
                                '';
                            final type = (data['consult_mode'] as String?) ??
                                (data['appointment_type'] as String?) ??
                                'Domicile';
                            final day = (data['day'] as String?) ?? '';
                            final timeSlot = (data['time_slot'] as String?) ?? '';
                            final sympto = day.isNotEmpty
                                ? (day + (timeSlot.isNotEmpty ? ' • $timeSlot' : ''))
                                : ((data['symptoms'] as String?) ?? 'Consultation');
                            final patientUid = (data['patient_uid'] as String?) ??
                                (data['patient_id'] as String?) ??
                                paginatedDocs[index].id;

                            return InkWell(
                              splashColor: Colors.transparent,
                              focusColor: Colors.transparent,
                              hoverColor: Colors.transparent,
                              highlightColor: Colors.transparent,
                              onTap: () async {
                                context.pushNamed(
                                  ClinicDMPWidget.routeName,
                                  queryParameters: {
                                    if (patientUid.isNotEmpty) 'patientUid': patientUid,
                                    'patientName': patientName,
                                    if (patientPhoto.isNotEmpty) 'patientPhoto': patientPhoto,
                                    'symptoms': sympto,
                                  },
                                );
                              },
                              child: PatientCardWidget(
                                photo: patientPhoto,
                                name: patientName,
                                sympto: sympto,
                                type: type,
                                tagBg: FlutterFlowTheme.of(context).warning,
                              ),
                            );
                          },
                        ),
                        if (displayedDocs.length > _displayedCount)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16.0),
                            child: Center(
                              child: OutlinedButton3D.icon(
                                onPressed: () => setState(() => _displayedCount += 10),
                                icon: const Icon(Icons.expand_more_rounded, color: Color(0xFF007560)),
                                label: Text(
                                  'Voir plus (${displayedDocs.length - _displayedCount} restant(s))',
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
              ),
              const SizedBox(height: 32.0),
            ],
          ),
        ),
      ),
    );
  }
}
