import '/components/clinic_blood_card_widget.dart';
import '/flutter_flow/anim3d.dart';
import '/components/header_waves_background.dart';
import '/components/get_blood_widget.dart';
import '/components/nav_bar_user_widget.dart';
import '/flutter_flow/flutter_flow_choice_chips.dart';
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/app_i18n.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/flutter_flow/form_field_controller.dart';
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'blood_bank_list_model.dart';
export 'blood_bank_list_model.dart';

class BloodBankListWidget extends StatefulWidget {
  const BloodBankListWidget({super.key});

  static String routeName = 'BloodBankList';
  static String routePath = '/bloodBankList';

  @override
  State<BloodBankListWidget> createState() => _BloodBankListWidgetState();
}

class _BloodBankListWidgetState extends State<BloodBankListWidget> {
  late BloodBankListModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => BloodBankListModel());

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

  List<String> _extractGroups(Map<String, dynamic> data) {
    final dynamic raw = data['groups'] ?? data['blood_groups'] ?? data['available_groups'] ?? data['groupes'];
    if (raw is List) {
      return raw.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList();
    }
    if (raw is String && raw.trim().isNotEmpty) {
      return raw.split(RegExp(r'[,;•/|]+')).map((e) => e.trim()).where((s) => s.isNotEmpty).toList();
    }
    if (raw is Map) {
      return raw.keys.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList();
    }
    final dynamic stock = data['stock'] ?? data['inventory'];
    if (stock is Map) {
      return stock.keys.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList();
    }
    return [];
  }

  bool _matchesBloodGroup(List<String> groups, String selected) {
    final normSelected = selected.replaceAll(RegExp(r'\s+'), '').toUpperCase();
    for (var g in groups) {
      final normG = g.replaceAll(RegExp(r'\s+'), '').toUpperCase();
      if (normG == normSelected) return true;
    }
    return false;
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
          preferredSize: Size.fromHeight(150.0),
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
                          'assets/images/4243258.png',
                          width: 35.0,
                          height: 35.0,
                          fit: BoxFit.contain,
                        ),
                        Text(
                          AppI18n.instance.t('blood_bank'),
                          style: FlutterFlowTheme.of(context)
                              .bodyMedium
                              .override(
                                font: GoogleFonts.outfit(
                                  fontWeight: FontWeight.w600,
                                  fontStyle: FlutterFlowTheme.of(context)
                                      .bodyMedium
                                      .fontStyle,
                                ),
                                color: FlutterFlowTheme.of(context).onPrimary,
                                fontSize: 18.0,
                                letterSpacing: 0.0,
                                fontWeight: FontWeight.w600,
                                fontStyle: FlutterFlowTheme.of(context)
                                    .bodyMedium
                                    .fontStyle,
                                lineHeight: 1.5,
                              ),
                        ),
                      ].divide(SizedBox(width: 10.0)),
                    ),
                    FlutterFlowIconButton(
                      borderRadius: 8.0,
                      buttonSize: 40.0,
                      fillColor: Colors.transparent,
                      icon: Icon(
                        Icons.tune_rounded,
                        color: Colors.white,
                        size: 24.0,
                      ),
                      onPressed: () {
                        print('IconButton pressed ...');
                      },
                    ),
                  ],
                ),
                Text(
                  AppI18n.instance.t('blood_bank_subtitle'),
                  style: FlutterFlowTheme.of(context).bodySmall.override(
                        font: GoogleFonts.outfit(
                          fontWeight:
                              FlutterFlowTheme.of(context).bodySmall.fontWeight,
                          fontStyle:
                              FlutterFlowTheme.of(context).bodySmall.fontStyle,
                        ),
                        color: FlutterFlowTheme.of(context).onprimary80,
                        letterSpacing: 0.0,
                        fontWeight:
                            FlutterFlowTheme.of(context).bodySmall.fontWeight,
                        fontStyle:
                            FlutterFlowTheme.of(context).bodySmall.fontStyle,
                        lineHeight: 1.5,
                      ),
                ),
                Container(
                  height: 40.0,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0x2B381313), Color(0x8D8E5B5D)],
                      stops: [0.0, 1.0],
                      begin: AlignmentDirectional(1.0, 0.0),
                      end: AlignmentDirectional(-1.0, 0),
                    ),
                    borderRadius: BorderRadius.circular(8.0),
                    shape: BoxShape.rectangle,
                    border: Border.all(
                      color: Color(0x86E0E5E3),
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(8.0),
                    child: Container(
                      child: Row(
                        mainAxisSize: MainAxisSize.max,
                        mainAxisAlignment: MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Image.asset(
                            'assets/images/images__6_-removebg-preview.png',
                            width: 35.0,
                            height: 35.0,
                            fit: BoxFit.contain,
                          ),
                          Expanded(
                            child: Text(
                              AppI18n.instance.t('donate_blood_banner'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: FlutterFlowTheme.of(context)
                                  .bodySmall
                                  .override(
                                    font: GoogleFonts.outfit(
                                      fontWeight: FlutterFlowTheme.of(context)
                                          .bodySmall
                                          .fontWeight,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .bodySmall
                                          .fontStyle,
                                    ),
                                    color:
                                        FlutterFlowTheme.of(context).onprimary80,
                                    letterSpacing: 0.0,
                                    fontWeight: FlutterFlowTheme.of(context)
                                        .bodySmall
                                        .fontWeight,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .bodySmall
                                        .fontStyle,
                                    lineHeight: 1.5,
                                  ),
                            ),
                          ),
                        ].divide(SizedBox(width: 16.0)),
                      ),
                    ),
                  ),
                ),
              ].divide(SizedBox(height: 10.0)),
            ),
            actions: [],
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
                  child: Container(
                    child: SingleChildScrollView(
                      primary: false,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: EdgeInsets.all(12.0),
                            child: Container(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.start,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    AppI18n.instance.t('blood_groups'),
                                    style: FlutterFlowTheme.of(context)
                                        .labelLarge
                                        .override(
                                          font: GoogleFonts.outfit(
                                            fontWeight: FontWeight.bold,
                                            fontStyle:
                                                FlutterFlowTheme.of(context)
                                                    .labelLarge
                                                    .fontStyle,
                                          ),
                                          color: FlutterFlowTheme.of(context)
                                              .secondaryText,
                                          letterSpacing: 0.0,
                                          fontWeight: FontWeight.bold,
                                          fontStyle:
                                              FlutterFlowTheme.of(context)
                                                  .labelLarge
                                                  .fontStyle,
                                          lineHeight: 1.4,
                                        ),
                                  ),
                                  FlutterFlowChoiceChips(
                                    options: [
                                      ChipData('Tous'),
                                      ChipData('A +'),
                                      ChipData('A -'),
                                      ChipData('B +'),
                                      ChipData('B -'),
                                      ChipData('AB +'),
                                      ChipData('AB -'),
                                      ChipData('O +'),
                                      ChipData('O -')
                                    ],
                                    onChanged: (val) => safeSetState(() =>
                                        _model.choiceChipsValue =
                                            val?.firstOrNull),
                                    selectedChipStyle: ChipStyle(
                                      backgroundColor: Color(0xFECC0F0F),
                                      textStyle: FlutterFlowTheme.of(context)
                                          .bodyMedium
                                          .override(
                                            font: GoogleFonts.outfit(
                                              fontWeight:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .fontWeight,
                                              fontStyle:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .fontStyle,
                                            ),
                                            color: FlutterFlowTheme.of(context)
                                                .secondaryBackground,
                                            letterSpacing: 0.0,
                                            fontWeight:
                                                FlutterFlowTheme.of(context)
                                                    .bodyMedium
                                                    .fontWeight,
                                            fontStyle:
                                                FlutterFlowTheme.of(context)
                                                    .bodyMedium
                                                    .fontStyle,
                                          ),
                                      iconColor: Colors.white,
                                      iconSize: 16.0,
                                      elevation: 0.0,
                                      borderRadius: BorderRadius.circular(8.0),
                                    ),
                                    unselectedChipStyle: ChipStyle(
                                      backgroundColor:
                                          FlutterFlowTheme.of(context)
                                              .secondaryBackground,
                                      textStyle: FlutterFlowTheme.of(context)
                                          .bodyMedium
                                          .override(
                                            font: GoogleFonts.outfit(
                                              fontWeight:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .fontWeight,
                                              fontStyle:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .fontStyle,
                                            ),
                                            color: FlutterFlowTheme.of(context)
                                                .secondaryText,
                                            letterSpacing: 0.0,
                                            fontWeight:
                                                FlutterFlowTheme.of(context)
                                                    .bodyMedium
                                                    .fontWeight,
                                            fontStyle:
                                                FlutterFlowTheme.of(context)
                                                    .bodyMedium
                                                    .fontStyle,
                                          ),
                                      iconColor: FlutterFlowTheme.of(context)
                                          .secondaryText,
                                      iconSize: 16.0,
                                      elevation: 0.0,
                                      borderRadius: BorderRadius.circular(8.0),
                                    ),
                                    chipSpacing: 14.0,
                                    rowSpacing: 12.0,
                                    multiselect: false,
                                    alignment: WrapAlignment.start,
                                    controller:
                                        _model.choiceChipsValueController ??=
                                            FormFieldController<List<String>>(
                                      [],
                                    ),
                                    wrapped: true,
                                  ),
                                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                                    stream: FirebaseFirestore.instance.collection('blood_banks').snapshots(),
                                    builder: (context, snapshot) {
                                      if (snapshot.hasError) {
                                        return Center(
                                          child: Padding(
                                            padding: EdgeInsets.symmetric(vertical: 40.0, horizontal: 20.0),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.bloodtype_outlined, size: 56.0, color: Color(0xFFCC0F0F)),
                                                SizedBox(height: 12.0),
                                                Text(
                                                  AppI18n.instance.t('error_loading_blood_banks'),
                                                  textAlign: TextAlign.center,
                                                  style: FlutterFlowTheme.of(context).titleMedium.override(
                                                    font: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                                                  ),
                                                ),
                                                SizedBox(height: 6.0),
                                                Text(
                                                  AppI18n.instance.t('check_connection_retry'),
                                                  textAlign: TextAlign.center,
                                                  style: FlutterFlowTheme.of(context).labelMedium,
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      }
                                      if (!snapshot.hasData) {
                                        return Center(
                                          child: Padding(
                                            padding: EdgeInsets.all(20.0),
                                            child: CircularProgressIndicator(
                                              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFCC0F0F)),
                                            ),
                                          ),
                                        );
                                      }
                                      var docs = snapshot.data!.docs;
                                      final selectedFilter = _model.choiceChipsValue;
                                      if (selectedFilter != null && selectedFilter != 'Tous') {
                                        docs = docs.where((d) {
                                          final groups = _extractGroups(d.data());
                                          return _matchesBloodGroup(groups, selectedFilter);
                                        }).toList();
                                      }
                                      // Filtre Ville
                                       final _selBBCity = FFAppState().selectedCity;
                                       if (_selBBCity.isNotEmpty && _selBBCity != 'Toutes') {
                                         docs = docs.where((d) {
                                           final data = d.data();
                                           final c = ((data['city'] as String?) ?? (data['location'] as String?) ?? '').toLowerCase().replaceAll('-', ' ');
                                           final q = _selBBCity.toLowerCase().replaceAll('-', ' ');
                                           return c.contains(q) || q.contains(c.split(',').first.trim());
                                         }).toList();
                                       }
                                      if (docs.isEmpty) {
                                        return Center(
                                          child: Padding(
                                            padding: EdgeInsets.symmetric(vertical: 40.0, horizontal: 20.0),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.bloodtype_outlined, size: 56.0, color: Color(0xFFCC0F0F)),
                                                SizedBox(height: 12.0),
                                                Text(
                                                  selectedFilter != null && selectedFilter != 'Tous'
                                                      ? '${AppI18n.instance.t('no_blood_bank_for_group')} $selectedFilter'
                                                      : AppI18n.instance.t('no_blood_bank_available'),
                                                  textAlign: TextAlign.center,
                                                  style: FlutterFlowTheme.of(context).titleMedium.override(
                                                    font: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                                                  ),
                                                ),
                                                SizedBox(height: 6.0),
                                                Text(
                                                  selectedFilter != null && selectedFilter != 'Tous'
                                                      ? AppI18n.instance.t('try_other_blood_group')
                                                      : AppI18n.instance.t('blood_banks_appear_here'),
                                                  textAlign: TextAlign.center,
                                                  style: FlutterFlowTheme.of(context).labelMedium,
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      }
                                      return Column(
                                        children: docs.map((doc) {
                                          final data = doc.data();
                                          final name = (data['name'] as String?)?.trim() ?? 'Banque de Sang';
                                          final location = (data['location'] as String?) ?? (data['address'] as String?) ?? (data['city'] as String?) ?? 'Brazzaville';
                                          final distance = (data['distance'] as String?) ?? '';
                                          final cover = (data['cover'] as String?) ?? (data['photo_url'] as String?);
                                          final phone = (data['phone'] as String?) ?? (data['phoneNumber'] as String?) ?? '';
                                          // ─── Groupes sanguins depuis Firestore ───
                                          final groups = _extractGroups(data);

                                          return ClinicBloodCardWidget(
                                            name: name,
                                            location: location,
                                            distance: distance,
                                            cover: cover,
                                            groups: groups,
                                            selectedGroup: _model.choiceChipsValue != 'Tous' ? _model.choiceChipsValue : null,
                                            buyBlood: () async {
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
                                                      child: GetBloodWidget(),
                                                    ),
                                                  );
                                                },
                                              );
                                            },
                                            contactClinic: () async {
                                              if (phone.isNotEmpty) {
                                                await launchURL('tel:$phone');
                                              }
                                            },
                                          );
                                        }).toList().divide(SizedBox(height: 24.0)),
                                      );
                                    },
                                  ),
                                ].divide(SizedBox(height: 24.0)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Align(
              alignment: AlignmentDirectional(0.0, 1.0),
              child: Container(
                width: double.infinity,
                height: 100.0,
                decoration: BoxDecoration(),
                child: Align(
                  alignment: AlignmentDirectional(0.0, 1.0),
                  child: wrapWithModel(
                    model: _model.navBarUserModel,
                    updateCallback: () => safeSetState(() {}),
                    child: NavBarUserWidget(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
