import '/components/labo_card_widget.dart';
import '/auth/staff_access.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/components/header_waves_background.dart';
import '/components/nav_bar_clinic_widget.dart';
import '/components/suivie_card_widget.dart';
import '/components/track_card_widget.dart';
import '/flutter_flow/flutter_flow_choice_chips.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/flutter_flow/form_field_controller.dart';
import 'dart:ui';
import '/index.dart';
import '/auth/role_guard.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/establishment_service.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'clinic_labo_model.dart';
export 'clinic_labo_model.dart';

class ClinicLaboWidget extends StatefulWidget {
  const ClinicLaboWidget({super.key});

  static String routeName = 'ClinicLabo';
  static String routePath = '/clinicLabo';

  @override
  State<ClinicLaboWidget> createState() => _ClinicLaboWidgetState();
}

class _ClinicLaboWidgetState extends State<ClinicLaboWidget>
    with TickerProviderStateMixin {
  late ClinicLaboModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();
  int _selectedTab = 0;
  String _clinicId = currentUserUid;
  String _staffRole = '';
  String _staffService = '';
  bool get _isLabService => RegExp(r'labo|imagerie|radio|biolog').hasMatch(_staffService.toLowerCase());
  // Validation : établissement, biologiste, ou chef du service Laboratoire / Imagerie.
  bool get _canValidate =>
      _staffRole.isEmpty || _staffRole == 'biologiste' || (_staffRole == 'chef_service' && _isLabService);

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => ClinicLaboModel());

    _model.tabBarController = TabController(
      vsync: this,
      length: 3,
      initialIndex: 0,
    )..addListener(() => safeSetState(() {}));

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final staff = await currentStaffProfile();
      if (staff != null) {
        _clinicId = (staff['clinic_id'] ?? currentUserUid).toString();
        _staffRole = (staff['staff_role'] ?? '').toString();
        _staffService = (staff['service_name'] ?? '').toString();
        safeSetState(() {});
        return;
      }
      safeSetState(() {});
      await guardRole(context, 'clinique');
    });
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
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
        backgroundColor: Color(0xFFF8F9FA),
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
                      Icons.arrow_back_rounded,
                      color: FlutterFlowTheme.of(context).secondaryBackground,
                      size: 24.0,
                    ),
                  ),
                  Text(
                    'Mon Laboratoire',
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
                  const SizedBox(width: 24.0),
                ],
              ),
            ].divide(SizedBox(height: 10.0)),
          ),
          actions: [],
          centerTitle: false,
          elevation: 4.0,
        ),
        body: SafeArea(
          child: Stack(
            alignment: AlignmentDirectional(0.0, -1.0),
            children: [
              Column(
                mainAxisSize: MainAxisSize.max,
                children: [
                  // Header "EXAMENS & ANALYSES"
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
                        Expanded(
                          child: Text(
                            'EXAMENS & ANALYSES',
                            style: FlutterFlowTheme.of(context)
                                .titleLarge
                                .override(
                                  font: GoogleFonts.outfit(
                                    fontWeight: FontWeight.bold,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .titleLarge
                                        .fontStyle,
                                  ),
                                  color: FlutterFlowTheme.of(context)
                                      .primaryText,
                                  letterSpacing: 0.0,
                                  fontWeight: FontWeight.bold,
                                  fontStyle: FlutterFlowTheme.of(context)
                                      .titleLarge
                                      .fontStyle,
                                  lineHeight: 1.4,
                                ),
                          ),
                        ),
                      ].divide(SizedBox(width: 8.0)),
                    ),
                  ),
                  // Onglets Imagerie / Biologie / Suivie
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Row(
                            children: [
                              for (final entry in [
                                (0, 'Imagerie'),
                                (1, 'Biologie'),
                                (2, 'Suivi'),
                              ])
                                TextButton3D(
                                  onPressed: () {
                                    setState(() => _selectedTab = entry.$1);
                                  },
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
                                    decoration: BoxDecoration(
                                      border: Border(
                                        bottom: BorderSide(
                                          color: _selectedTab == entry.$1
                                              ? const Color(0xFF007560)
                                              : Colors.transparent,
                                          width: 3.0,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      entry.$2,
                                      style: GoogleFonts.outfit(
                                        fontSize: 15.0,
                                        fontWeight: _selectedTab == entry.$1 ? FontWeight.bold : FontWeight.w500,
                                        color: _selectedTab == entry.$1
                                            ? FlutterFlowTheme.of(context).primaryText
                                            : FlutterFlowTheme.of(context).secondaryText,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: _selectedTab == 0
                              ? _buildLaboTab(
                                  chips: [
                                    ChipData('Radio'),
                                    ChipData('Échographie'),
                                    ChipData('Endoscopie'),
                                    ChipData('IRM'),
                                    ChipData('Mammographie'),
                                    ChipData('ECG'),
                                    ChipData('Scanner'),
                                  ],
                                  chipController: _model
                                          .choiceChipsValueController1 ??=
                                      FormFieldController<List<String>>([]),
                                  onChipChanged: (val) => safeSetState(
                                      () => _model.choiceChipsValue1 =
                                          val?.firstOrNull),
                                  selectedValue: _model.choiceChipsValue1,
                                  orderType: 'imagerie',
                                )
                              : _selectedTab == 1
                                  ? _buildLaboTab(
                                      chips: [
                                        ChipData('VIH'),
                                        ChipData('Bilan rénal'),
                                        ChipData('Glycémie'),
                                        ChipData('NFS'),
                                        ChipData('GERH'),
                                        ChipData('Bilan hépatique'),
                                        ChipData('Groupe sanguin'),
                                      ],
                                      chipController: _model
                                              .choiceChipsValueController2 ??=
                                          FormFieldController<List<String>>([]),
                                      onChipChanged: (val) => safeSetState(
                                          () => _model.choiceChipsValue2 =
                                              val?.firstOrNull),
                                      selectedValue: _model.choiceChipsValue2,
                                      orderType: 'biologie',
                                    )
                                  : _buildSuivieTab(),
                        ),
                      ],
                    ),
                  ),
                  // Bottom padding for NavBar
                  SizedBox(height: 16.0),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Construit un onglet Imagerie ou Biologie connecté à Firestore.
  Widget _buildLaboTab({
    required List<ChipData> chips,
    required FormFieldController<List<String>> chipController,
    required void Function(List<String>?) onChipChanged,
    required String? selectedValue,
    required String orderType,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.max,
      children: [
        SizedBox(height: 10.0),
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(16.0, 0.0, 16.0, 0.0),
          child: FlutterFlowChoiceChips(
            options: chips,
            onChanged: onChipChanged,
            selectedChipStyle: ChipStyle(
              backgroundColor: const Color(0xFF007560),
              textStyle: FlutterFlowTheme.of(context).bodyMedium.override(
                    font: GoogleFonts.outfit(),
                    color: FlutterFlowTheme.of(context).secondaryBackground,
                    letterSpacing: 0.0,
                  ),
              iconColor: FlutterFlowTheme.of(context).secondaryBackground,
              iconSize: 16.0,
              elevation: 0.0,
              borderRadius: BorderRadius.circular(8.0),
            ),
            unselectedChipStyle: ChipStyle(
              backgroundColor:
                  FlutterFlowTheme.of(context).secondaryBackground,
              textStyle: FlutterFlowTheme.of(context).bodyMedium.override(
                    font: GoogleFonts.outfit(),
                    color: FlutterFlowTheme.of(context).secondaryText,
                    letterSpacing: 0.0,
                  ),
              iconColor: FlutterFlowTheme.of(context).secondaryText,
              iconSize: 16.0,
              elevation: 0.0,
              borderRadius: BorderRadius.circular(8.0),
            ),
            chipSpacing: 8.0,
            rowSpacing: 8.0,
            multiselect: false,
            alignment: WrapAlignment.start,
            controller: chipController,
            wrapped: true,
          ),
        ),
        SizedBox(height: 8.0),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('lab_orders')
                .where('clinic_uid', isEqualTo: _clinicId)
                .where('order_type', isEqualTo: orderType)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('Erreur Firestore : ${snapshot.error}', style: TextStyle(color: Colors.red)),
                  ),
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(
                  child: CircularProgressIndicator(
                    color: const Color(0xFF007560),
                  ),
                );
              }

              final docs = (snapshot.data?.docs ?? [])
                  .where((d) => ((d.data() as Map<String, dynamic>)['status'] ?? 'pending') == 'pending')
                  .toList()
                ..sort((a, b) {
                  final ta = ((a.data() as Map<String, dynamic>)['created_at'] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
                  final tb = ((b.data() as Map<String, dynamic>)['created_at'] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
                  return tb.compareTo(ta);
                });

              // Filtre chip si sélectionné
              final filtered = selectedValue != null && selectedValue.isNotEmpty
                  ? docs.where((d) {
                      final examName = ((d.data()
                                  as Map<String, dynamic>)['exam_name'] ??
                              '')
                          .toString()
                          .toLowerCase();
                      return examName.contains(selectedValue.toLowerCase());
                    }).toList()
                  : docs;

              if (filtered.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.science_outlined,
                          size: 48,
                          color: FlutterFlowTheme.of(context).secondaryText),
                      SizedBox(height: 12),
                      Text(
                        'Aucun examen en attente',
                        style: GoogleFonts.outfit(
                          color: FlutterFlowTheme.of(context).secondaryText,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView3D.separated(
                padding: EdgeInsets.all(16.0),
                itemCount: filtered.length,
                separatorBuilder: (_, __) => SizedBox(height: 16.0),
                itemBuilder: (context, i) {
                  final data =
                      filtered[i].data() as Map<String, dynamic>;
                  final patientName =
                      (data['patient_name'] as String?) ?? 'Patient';
                  final examName =
                      (data['exam_name'] as String?) ?? orderType;
                  final price = data['price'] ?? data['prix'] ?? 0;
                  final createdAt =
                      (data['created_at'] as Timestamp?)?.toDate() ??
                          DateTime.now();
                  final orderId = filtered[i].id;

                  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    _paymentTag(data),
                    LaboCardWidget(
                    patient: patientName,
                    examenName: examName,
                    price: price is int ? price : int.tryParse(price.toString()) ?? 0,
                    date: createdAt,
                    sendOrder: () async {
                      if ((data['invoice_id'] ?? '').toString().isNotEmpty && data['paid'] != true && data['urgent'] != true) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('Facture non payée : le patient doit d\'abord passer à la caisse.'),
                          backgroundColor: Colors.orange,
                        ));
                        return;
                      }
                      try {
                        await FirebaseFirestore.instance
                            .collection('lab_orders')
                            .doc(orderId)
                            .update({
                          'status': 'accepted',
                          'lab_stage': 'prelevement',
                        });
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Commande acceptée — envoyée au poste Prélèvement ✓'),
                              backgroundColor: Color(0xFF007560),
                            ),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red),
                          );
                        }
                      }
                    },
                  ),
                  ]);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  /// Construit l'onglet Suivie connecté à Firestore.
  Widget _buildSuivieTab() {
    return Column(
      mainAxisSize: MainAxisSize.max,
      children: [
        Align(
          alignment: AlignmentDirectional(-1.0, 0.0),
          child: Padding(
            padding: EdgeInsets.all(16.0),
            child: FlutterFlowChoiceChips(
              options: [
                ChipData('En attente'),
                ChipData('En cours'),
                ChipData('Terminé'),
              ],
              onChanged: (val) => safeSetState(
                  () => _model.choiceChipsValue3 = val?.firstOrNull),
              selectedChipStyle: ChipStyle(
                backgroundColor: const Color(0xFF007560),
                textStyle: FlutterFlowTheme.of(context).bodyMedium.override(
                      font: GoogleFonts.outfit(),
                      color:
                          FlutterFlowTheme.of(context).secondaryBackground,
                      letterSpacing: 0.0,
                    ),
                iconColor: FlutterFlowTheme.of(context).secondaryBackground,
                iconSize: 16.0,
                elevation: 0.0,
                borderRadius: BorderRadius.circular(8.0),
              ),
              unselectedChipStyle: ChipStyle(
                backgroundColor:
                    FlutterFlowTheme.of(context).secondaryBackground,
                textStyle: FlutterFlowTheme.of(context).bodyMedium.override(
                      font: GoogleFonts.outfit(),
                      color: FlutterFlowTheme.of(context).secondaryText,
                      letterSpacing: 0.0,
                    ),
                iconColor: FlutterFlowTheme.of(context).secondaryText,
                iconSize: 16.0,
                elevation: 0.0,
                borderRadius: BorderRadius.circular(8.0),
              ),
              chipSpacing: 8.0,
              rowSpacing: 8.0,
              multiselect: false,
              alignment: WrapAlignment.start,
              controller: _model.choiceChipsValueController3 ??=
                  FormFieldController<List<String>>([]),
              wrapped: true,
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('lab_orders')
                .where('clinic_uid', isEqualTo: _clinicId)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('Erreur Firestore : ${snapshot.error}', style: TextStyle(color: Colors.red)),
                  ),
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(
                  child: CircularProgressIndicator(
                    color: const Color(0xFF007560),
                  ),
                );
              }

              final docs = (snapshot.data?.docs ?? []).toList()
                ..sort((a, b) {
                  final ta = ((a.data() as Map<String, dynamic>)['created_at'] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
                  final tb = ((b.data() as Map<String, dynamic>)['created_at'] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
                  return tb.compareTo(ta);
                });

              // Filtre par statut si chip sélectionné
              final statusFilter = _model.choiceChipsValue3;
              final filtered = statusFilter != null && statusFilter.isNotEmpty
                  ? docs.where((d) {
                      final status = ((d.data()
                                  as Map<String, dynamic>)['status'] ??
                              '')
                          .toString()
                          .toLowerCase();
                      final filterLow = statusFilter.toLowerCase();
                      if (filterLow.contains('attente'))
                        return status == 'pending' || status == 'en attente';
                      if (filterLow.contains('cours'))
                        return status == 'accepted' || status == 'en cours';
                      if (filterLow.contains('termin'))
                        return status == 'done' || status == 'terminé';
                      return true;
                    }).toList()
                  : docs;

              if (filtered.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.assignment_outlined,
                          size: 48,
                          color: FlutterFlowTheme.of(context).secondaryText),
                      SizedBox(height: 12),
                      Text(
                        'Aucun suivi disponible',
                        style: GoogleFonts.outfit(
                          color: FlutterFlowTheme.of(context).secondaryText,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView3D.separated(
                padding: EdgeInsets.fromLTRB(16.0, 0, 16.0, 16.0),
                itemCount: filtered.length,
                separatorBuilder: (_, __) => SizedBox(height: 16.0),
                itemBuilder: (context, i) {
                  final data =
                      filtered[i].data() as Map<String, dynamic>;
                  final patientName =
                      (data['patient_name'] as String?) ??
                          (data['userName'] as String?) ??
                          'Patient';
                  final status =
                      (data['status'] as String?) ?? 'En attente';
                  final examType =
                      (data['exam_name'] as String?) ?? 'Examen';
                  final createdAt =
                      (data['created_at'] as Timestamp?)?.toDate();

                  return InkWell(
                    splashColor: Colors.transparent,
                    focusColor: Colors.transparent,
                    hoverColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    onTap: () async {
                      await showModalBottomSheet3D(
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        enableDrag: false,
                        context: context,
                        builder: (ctx) {
                          return GestureDetector(
                            onTap: () {
                              FocusScope.of(ctx).unfocus();
                              FocusManager.instance.primaryFocus?.unfocus();
                            },
                            child: Padding(
                              padding:
                                  MediaQuery.viewInsetsOf(ctx),
                              child: TrackCardWidget(statu: status),
                            ),
                          );
                        },
                      ).then((value) => safeSetState(() {}));
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _paymentTag(data),
                        SuivieCardWidget(
                          patient: patientName,
                          exameType: examType,
                          statu: status,
                          time: createdAt,
                        ),
                        const SizedBox(height: 4),
                        Align(
                          alignment: Alignment.centerRight,
                          child: OutlinedButton3D.icon(
                            onPressed: () => _showLabStageAndValidationDialog(
                              orderId: filtered[i].id,
                              data: data,
                              patientName: patientName,
                              examType: examType,
                            ),
                            icon: const Icon(Icons.biotech_rounded, size: 15, color: Color(0xFF007560)),
                            label: Text(
                              'Poste / Valider résultat',
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF007560),
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0xFF007560)),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _showLabStageAndValidationDialog({
    required String orderId,
    required Map<String, dynamic> data,
    required String patientName,
    required String examType,
  }) async {
    // Un résultat validé est figé : seul un biologiste (ou le chef) le corrige, avec un motif.
    final isDone = (data['status'] ?? '') == 'done';
    if (isDone && !_canValidate) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Résultat validé : seul un biologiste ou le chef de service peut le corriger.'),
        backgroundColor: Colors.orange,
      ));
      return;
    }
    final correctionCtrl = TextEditingController();
    // Le prélèvement attend le paiement de la facture (sauf urgence et anciens examens sans facture).
    final unpaid = (data['invoice_id'] ?? '').toString().isNotEmpty && data['paid'] != true && data['urgent'] != true;
    String selectedStage = isDone ? 'done' : ((data['lab_stage'] as String?) ?? 'pending');
    bool isCritical = data['is_critical'] == true;
    // Avant validation, le résultat saisi est un brouillon rangé à part (invisible du patient).
    final draftRef = FirebaseFirestore.instance.collection('lab_orders').doc(orderId).collection('drafts').doc('current');
    String draftText = (data['result_summary'] as String?) ?? '';
    if (!isDone) {
      try {
        final dr = await draftRef.get();
        draftText = (dr.data()?['result_summary'] as String?) ?? draftText;
      } catch (_) {}
    }
    if (!mounted) return;
    final resultCtrl = TextEditingController(text: draftText);
    final criticalCtrl = TextEditingController(text: (data['critical_note'] as String?) ?? '');

    final allStages = [
      {'id': 'pending', 'label': '1. Accueil / En attente'},
      {'id': 'prelevement', 'label': '2. Poste Prélèvement'},
      {'id': 'paillasse', 'label': '3. Poste Paillasse / Analyse'},
      {'id': 'validation_biologiste', 'label': '4. Validation Biologique'},
      {'id': 'done', 'label': '5. Validé & Résultat envoyé'},
    ];
    // Seuls le biologiste, le chef de service ou l'établissement valident.
    final stages = isDone
        ? allStages.where((s) => s['id'] == 'done').toList()
        : unpaid
            ? allStages.where((s) => s['id'] == 'pending').toList()
            : _canValidate
                ? allStages
                : allStages
                    .where((s) => s['id'] != 'validation_biologiste' && s['id'] != 'done')
                    // Pas de retour en arrière (réservé au validateur).
                    .skipWhile((s) => s['id'] != selectedStage)
                    .toList();

    await showDialog3D(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Text3D(child: Text('$examType — $patientName', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15))),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  value: stages.any((s) => s['id'] == selectedStage) ? selectedStage : 'pending',
                  decoration: InputDecoration(
                    labelText: 'Poste / Étape',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  items: stages
                      .map((s) => DropdownMenuItem<String>(
                            value: s['id'],
                            child: Text(s['label']!, style: GoogleFonts.outfit(fontSize: 13)),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDlg(() => selectedStage = v);
                  },
                ),
                if (unpaid) ...[
                  const SizedBox(height: 8),
                  Text('⏳ Facture non payée : le prélèvement attend le passage à la caisse.',
                      style: GoogleFonts.outfit(fontSize: 12, color: Colors.orange.shade800, fontWeight: FontWeight.w600)),
                ],
                if (isDone) ...[
                  const SizedBox(height: 8),
                  Field3D(child: TextField(
                    controller: correctionCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Motif de la correction *',
                      helperText: 'L\'ancien résultat est conservé et le prescripteur est prévenu.',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  )),
                ],
                const SizedBox(height: 12),
                Field3D(child: TextField(
                  controller: resultCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Résultat / Observation',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                )),
                if (selectedStage == 'validation_biologiste' || selectedStage == 'done') ...[
                  const SizedBox(height: 10),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: isCritical,
                    activeColor: Colors.red.shade700,
                    title: Text(
                      '🔴 Valeur critique (alerte obligatoire)',
                      style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.red.shade700),
                    ),
                    onChanged: (v) => setDlg(() => isCritical = v == true),
                  ),
                  if (isCritical)
                    Field3D(child: TextField(
                      controller: criticalCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Note critique *',
                        hintText: 'Ex: Taux de potassium = 6.8 mmol/L (Hyperkaliémie sévère)',
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Colors.red.shade400),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Colors.red.shade700, width: 1.5),
                        ),
                      ),
                    )),
                ],
              ],
            ),
          ),
          actions: [
            TextButton3D(onPressed: () => Navigator.pop(ctx), child: Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey))),
            ElevatedButton3D(
              style: ElevatedButton.styleFrom(
                backgroundColor: isCritical && (selectedStage == 'validation_biologiste' || selectedStage == 'done')
                    ? Colors.red.shade700
                    : const Color(0xFF007560),
              ),
              onPressed: () async {
                if (isCritical &&
                    (selectedStage == 'validation_biologiste' || selectedStage == 'done') &&
                    criticalCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Veuillez saisir la note de valeur critique avant de valider.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }
                if (isDone && correctionCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Indiquez le motif de la correction.'),
                    backgroundColor: Colors.red,
                  ));
                  return;
                }
                if (selectedStage == 'validation_biologiste' || selectedStage == 'done') {
                  await EstablishmentService.submitBiologistValidation(
                    previous: isDone ? data : null,
                    correctionReason: correctionCtrl.text.trim(),
                    labOrderId: orderId,
                    clinicId: _clinicId,
                    serviceId: (data['service_id'] as String?) ?? 'laboratoire',
                    serviceName: (data['service_name'] as String?) ?? 'Laboratoire',
                    patientUid: (data['patient_uid'] as String?) ?? '',
                    patientName: patientName,
                    examName: examType,
                    results: resultCtrl.text.trim(),
                    actorUid: currentUserUid,
                    actorName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Biologiste',
                    isCritical: isCritical,
                    criticalNote: criticalCtrl.text.trim(),
                    doctorUid: data['prescriber_uid'] as String?,
                  );
                } else {
                  final batch = FirebaseFirestore.instance.batch();
                  batch.update(FirebaseFirestore.instance.collection('lab_orders').doc(orderId), {
                    'lab_stage': selectedStage,
                    'status': selectedStage == 'pending' ? 'pending' : 'accepted',
                    'updated_at': FieldValue.serverTimestamp(),
                  });
                  batch.set(draftRef, {
                    'result_summary': resultCtrl.text.trim(),
                    'updated_by_uid': currentUserUid,
                    'updated_at': FieldValue.serverTimestamp(),
                  });
                  await batch.commit();
                }
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(isCritical && (selectedStage == 'validation_biologiste' || selectedStage == 'done')
                        ? '🔴 Résultat validé — ALERTE CRITIQUE envoyée'
                        : 'Statut laboratoire mis à jour ✓'),
                    backgroundColor: isCritical && (selectedStage == 'validation_biologiste' || selectedStage == 'done')
                        ? Colors.red.shade700
                        : const Color(0xFF007560),
                  ));
                }
              },
              child: Text(
                isCritical && (selectedStage == 'validation_biologiste' || selectedStage == 'done')
                    ? 'Valider + Alerter'
                    : 'Enregistrer',
                style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
    Future.delayed(const Duration(seconds: 1), resultCtrl.dispose); // après la fermeture
    Future.delayed(const Duration(seconds: 1), criticalCtrl.dispose); // après la fermeture
  }
}

/// Étiquette affichée sur chaque examen : urgence, payé ou non payé.
Widget _paymentTag(Map<String, dynamic> data) {
  final urgent = data['urgent'] == true;
  final hasInvoice = (data['invoice_id'] ?? '').toString().isNotEmpty;
  final paid = data['paid'] == true;
  final tags = <Widget>[];
  Widget chip(String text, Color color) => Container(
        margin: const EdgeInsets.only(left: 6, bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Text(text, style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
      );
  if (urgent) tags.add(chip('🚨 URGENT', Colors.red.shade700));
  if (hasInvoice) {
    tags.add(paid ? chip('✓ Payé', const Color(0xFF00A884)) : chip('⏳ Non payé', Colors.orange.shade800));
  }
  if (tags.isEmpty) return const SizedBox.shrink();
  return Row(mainAxisAlignment: MainAxisAlignment.end, children: tags);
}
