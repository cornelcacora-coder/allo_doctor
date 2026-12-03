import '/components/clinic_card_widget.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/components/header_waves_background.dart';
import '/components/get_medical_appointment_widget.dart';
import '/flutter_flow/flutter_flow_choice_chips.dart';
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
import 'clinic_list_model.dart';
export 'clinic_list_model.dart';

class ClinicListWidget extends StatefulWidget {
  const ClinicListWidget({super.key});

  static String routeName = 'ClinicList';
  static String routePath = '/clinicList';

  @override
  State<ClinicListWidget> createState() => _ClinicListWidgetState();
}

class _ClinicListWidgetState extends State<ClinicListWidget> {
  late ClinicListModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  /// Catégorie de service recherchée (null = tous les services).
  String? _serviceFilter;

  static const _serviceCategories = <(String, String)>[
    ('Urgences', 'urgence'),
    ('Consultations', 'consult'),
    ('Maternité', 'mater'),
    ('Pédiatrie', 'pedia'),
    ('Chirurgie', 'chir'),
    ('Laboratoire', 'labo'),
    ('Imagerie', 'imag'),
    ('Hospitalisation', 'hospit'),
  ];

  Widget _buildServiceFilter(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    Widget chip(String label, String? key) {
      final selected = _serviceFilter == key;
      return ChoiceChip(
        label: Text(label,
            style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: selected ? Colors.white : theme.primaryText)),
        selected: selected,
        showCheckmark: false,
        selectedColor: const Color(0xFF007560),
        backgroundColor: theme.secondaryBackground,
        side: BorderSide(color: selected ? const Color(0xFF007560) : theme.alternate),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        onSelected: (_) => safeSetState(() => _serviceFilter = key),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Trouver un service',
              style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w700, color: theme.secondaryText)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              chip('Tous', null),
              for (final c in _serviceCategories) chip(c.$1, c.$2),
            ],
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => ClinicListModel());

    _model.textController ??= TextEditingController();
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

  List<String> _extractServices(Map<String, dynamic> data) {
    final raw = data['services'] ?? data['specialty'] ?? data['specialite'];
    if (raw == null) return [];
    if (raw is List) {
      return raw.map((e) => e.toString().trim().toLowerCase()).where((s) => s.isNotEmpty).toList();
    }
    if (raw is String) {
      return raw
          .split(RegExp(r'[,;•|\n]'))
          .map((s) => s.trim().toLowerCase())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    return [raw.toString().trim().toLowerCase()];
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
                        InkWell(
                          splashColor: Colors.transparent,
                          focusColor: Colors.transparent,
                          hoverColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          onTap: () async {
                            context.safePop();
                          },
                          child: Icon(
                            Icons.arrow_back_ios_sharp,
                            color: FlutterFlowTheme.of(context).alternate,
                            size: 24.0,
                          ),
                        ),
                        Image.asset(
                          'assets/images/5987354.png',
                          width: 35.0,
                          height: 35.0,
                          fit: BoxFit.contain,
                        ),
                        Text(
                          ' ${AppI18n.instance.t('clinics_and_exams')}',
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
                  ],
                ),
                Text(
                  AppI18n.instance.t('clinic_subtitle'),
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
                    color: FlutterFlowTheme.of(context).secondaryBackground,
                    borderRadius: BorderRadius.circular(9999.0),
                    shape: BoxShape.rectangle,
                  ),
                  child: Padding(
                    padding:
                        EdgeInsetsDirectional.fromSTEB(20.0, 6.0, 6.0, 6.0),
                    child: Container(
                      child: Row(
                        mainAxisSize: MainAxisSize.max,
                        mainAxisAlignment: MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Container(
                              width: 200.0,
                              child: Field3D(child: TextFormField(
                                controller: _model.textController,
                                focusNode: _model.textFieldFocusNode,
                                autofocus: false,
                                enabled: true,
                                obscureText: false,
                                onChanged: (_) => safeSetState(() {}),
                                onFieldSubmitted: (_) {
                                  FocusScope.of(context).unfocus();
                                  safeSetState(() {});
                                },
                                decoration: InputDecoration(
                                  isDense: true,
                                  suffixIcon: (_model.textController?.text.isNotEmpty ?? false)
                                      ? IconButton3D(
                                          icon: Icon(Icons.clear_rounded, color: FlutterFlowTheme.of(context).secondaryText, size: 20),
                                          onPressed: () {
                                            _model.textController?.clear();
                                            safeSetState(() {});
                                          },
                                        )
                                      : null,
                                  labelStyle: FlutterFlowTheme.of(context)
                                      .labelMedium
                                      .override(
                                        font: GoogleFonts.outfit(
                                          fontWeight:
                                              FlutterFlowTheme.of(context)
                                                  .labelMedium
                                                  .fontWeight,
                                          fontStyle:
                                              FlutterFlowTheme.of(context)
                                                  .labelMedium
                                                  .fontStyle,
                                        ),
                                        letterSpacing: 0.0,
                                        fontWeight: FlutterFlowTheme.of(context)
                                            .labelMedium
                                            .fontWeight,
                                        fontStyle: FlutterFlowTheme.of(context)
                                            .labelMedium
                                            .fontStyle,
                                      ),
                                  hintText: AppI18n.instance.t('search_clinic_hint'),
                                  hintStyle: FlutterFlowTheme.of(context)
                                      .labelMedium
                                      .override(
                                        font: GoogleFonts.outfit(
                                          fontWeight:
                                              FlutterFlowTheme.of(context)
                                                  .labelMedium
                                                  .fontWeight,
                                          fontStyle:
                                              FlutterFlowTheme.of(context)
                                                  .labelMedium
                                                  .fontStyle,
                                        ),
                                        letterSpacing: 0.0,
                                        fontWeight: FlutterFlowTheme.of(context)
                                            .labelMedium
                                            .fontWeight,
                                        fontStyle: FlutterFlowTheme.of(context)
                                            .labelMedium
                                            .fontStyle,
                                      ),
                                  enabledBorder: OutlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Color(0x00000000),
                                      width: 1.0,
                                    ),
                                    borderRadius: BorderRadius.circular(8.0),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Color(0x00000000),
                                      width: 1.0,
                                    ),
                                    borderRadius: BorderRadius.circular(8.0),
                                  ),
                                  errorBorder: OutlineInputBorder(
                                    borderSide: BorderSide(
                                      color: FlutterFlowTheme.of(context).error,
                                      width: 1.0,
                                    ),
                                    borderRadius: BorderRadius.circular(8.0),
                                  ),
                                  focusedErrorBorder: OutlineInputBorder(
                                    borderSide: BorderSide(
                                      color: FlutterFlowTheme.of(context).error,
                                      width: 1.0,
                                    ),
                                    borderRadius: BorderRadius.circular(8.0),
                                  ),
                                  filled: true,
                                  fillColor: FlutterFlowTheme.of(context)
                                      .secondaryBackground,
                                ),
                                style: FlutterFlowTheme.of(context)
                                    .bodyMedium
                                    .override(
                                      font: GoogleFonts.outfit(
                                        fontWeight: FlutterFlowTheme.of(context)
                                            .bodyMedium
                                            .fontWeight,
                                        fontStyle: FlutterFlowTheme.of(context)
                                            .bodyMedium
                                            .fontStyle,
                                      ),
                                      letterSpacing: 0.0,
                                      fontWeight: FlutterFlowTheme.of(context)
                                          .bodyMedium
                                          .fontWeight,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .bodyMedium
                                          .fontStyle,
                                    ),
                                cursorColor:
                                    FlutterFlowTheme.of(context).primaryText,
                                enableInteractiveSelection: true,
                                validator: _model.textControllerValidator
                                    .asValidator(context),
                              )),
                            ),
                          ),
                          Icon(
                            Icons.search_rounded,
                            color: FlutterFlowTheme.of(context).primary,
                            size: 24.0,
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
                              child: SingleChildScrollView(
                                primary: false,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildServiceFilter(context),
                                    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                                     stream: FirebaseFirestore.instance
                                         .collection('users')
                                         .where('role', isEqualTo: 'clinique')
                                         .snapshots(),
                                     builder: (context, snapshot) {
                                       if (snapshot.hasError) {
                                         return Center(
                                           child: Padding(
                                             padding: EdgeInsets.symmetric(vertical: 40.0, horizontal: 20.0),
                                             child: Column(
                                               mainAxisSize: MainAxisSize.min,
                                               children: [
                                                 Icon(Icons.local_hospital_outlined, size: 56.0, color: Color(0xFF007560)),
                                                 SizedBox(height: 12.0),
                                                 Text(
                                                   AppI18n.instance.t('no_clinic_available'),
                                                   textAlign: TextAlign.center,
                                                   style: FlutterFlowTheme.of(context).titleMedium.override(
                                                     font: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                                                   ),
                                                 ),
                                                 SizedBox(height: 6.0),
                                                 Text(
                                                   AppI18n.instance.t('clinics_appear_here'),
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
                                               valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF007560)),
                                             ),
                                           ),
                                         );
                                       }
                                        var docs = snapshot.data!.docs;
                                        // Établissements non vérifiés (en attente ou refusés) : non proposés aux patients.
                                        docs = docs.where((d) => !const ['pending', 'rejected', 'en_attente'].contains(d.data()['verification_status'])).toList();
                                        final searchQuery = _model.textController?.text.trim().toLowerCase() ?? '';
                                        if (searchQuery.isNotEmpty) {
                                          docs = docs.where((d) {
                                            final data = d.data();
                                            final name = ((data['display_name'] as String?) ??
                                                (data['name'] as String?) ??
                                                (data['displayName'] as String?) ??
                                                '').toLowerCase();
                                            final city = (data['city'] as String? ?? '').toLowerCase();
                                            final addr = (data['address'] as String? ?? (data['location'] as String? ?? '')).toLowerCase();
                                            final services = _extractServices(data);
                                            return name.contains(searchQuery) ||
                                                city.contains(searchQuery) ||
                                                addr.contains(searchQuery) ||
                                                services.any((s) => s.contains(searchQuery));
                                          }).toList();
                                        }
                                        // Filtre Ville
                                        final _selClinicCity = FFAppState().selectedCity;
                                        if (_selClinicCity.isNotEmpty && _selClinicCity != 'Toutes') {
                                          docs = docs.where((d) {
                                            final data = d.data();
                                            final c = ((data['city'] as String?) ?? (data['ville'] as String?) ?? '').toLowerCase().replaceAll('-', ' ');
                                            final q = _selClinicCity.toLowerCase().replaceAll('-', ' ');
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
                                                 Icon(Icons.local_hospital_outlined, size: 56.0, color: Color(0xFF007560)),
                                                 SizedBox(height: 12.0),
                                                 Text(
                                                   AppI18n.instance.t('no_clinic_available'),
                                                   textAlign: TextAlign.center,
                                                   style: FlutterFlowTheme.of(context).titleMedium.override(
                                                     font: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                                                   ),
                                                 ),
                                                 SizedBox(height: 6.0),
                                                 Text(
                                                   AppI18n.instance.t('clinics_appear_here'),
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
                                           final name = ((data['display_name'] as String?) ??
                                                (data['name'] as String?) ??
                                                (data['displayName'] as String?) ??
                                                'Clinique').trim();
                                           final location = (data['address'] as String?) ?? (data['city'] as String?) ?? (data['location'] as String?) ?? 'Brazzaville';
                                           final cover = (data['cover'] as String?) ?? (data['photo_url'] as String?);
                                           final phone = (data['phone_number'] as String?) ?? (data['phone'] as String?) ?? (data['phoneNumber'] as String?) ?? '';

                                           Future<void> openBooking({String? serviceId, String? serviceName}) async {
                                             await showModalBottomSheet3D(
                                               isScrollControlled: true,
                                               backgroundColor: Colors.transparent,
                                               enableDrag: false,
                                               context: context,
                                               builder: (context) => GestureDetector(
                                                 onTap: () => FocusScope.of(context).unfocus(),
                                                 child: Padding(
                                                   padding: MediaQuery.viewInsetsOf(context),
                                                   child: GetMedicalAppointmentWidget(
                                                     isDoctorView: false,
                                                     clinicId: doc.id,
                                                     clinicName: name,
                                                     initialServiceId: serviceId,
                                                     initialServiceName: serviceName,
                                                   ),
                                                 ),
                                               ),
                                             );
                                             safeSetState(() {});
                                           }

                                           return ClinicCardWidget(
                                             name: name,
                                             location: location,
                                             cover: cover,
                                             clinicId: doc.id,
                                             serviceFilter: _serviceFilter,
                                             onSelectService: (id, svcName) =>
                                                 openBooking(serviceId: id, serviceName: svcName),
                                             contactClinic: () async {
                                               if (phone.isNotEmpty) {
                                                 await launchURL('https://wa.me/$phone');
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
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
