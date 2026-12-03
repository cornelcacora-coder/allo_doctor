import '/components/nav_bar_user_widget.dart';
import '/backend/pharmacy_directory_service.dart';
import '/flutter_flow/anim3d.dart';
import '/flutter_flow/buttons3d.dart';
import '/components/header_waves_background.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/app_i18n.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'pharma_list_model.dart';
import '/backend/city_filter_helper.dart';
import '/components/universal_chat_sheet.dart';
export 'pharma_list_model.dart';

class PharmaListWidget extends StatefulWidget {
  const PharmaListWidget({super.key});

  static String routeName = 'PharmaList';
  static String routePath = '/pharmaList';

  @override
  State<PharmaListWidget> createState() => _PharmaListWidgetState();
}

class _PharmaListWidgetState extends State<PharmaListWidget> {
  late PharmaListModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    // No mock seed
    _model = createModel(context, () => PharmaListModel());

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
                          'assets/images/science.png',
                          width: 35.0,
                          height: 35.0,
                          fit: BoxFit.contain,
                        ),
                        Text(
                          AppI18n.instance.t('pharmacies'),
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
                  AppI18n.instance.t('pharma_subtitle'),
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
                                  hintText: AppI18n.instance.t('search_medicine_hint'),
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
                            padding: EdgeInsets.all(24.0),
                            child: Container(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.start,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    AppI18n.instance.t('available_pharmacies'),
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
                                  ActiveCityFilterBar(
                                    onCityChanged: () => safeSetState(() {}),
                                  ),
                                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                                      stream: FirebaseFirestore.instance
                                          .collection('users')
                                          .where('role', whereIn: ['pharmacie', 'pharmacy', 'Pharmacie', 'pharmacien'])
                                          .snapshots(),
                                      builder: (context, usersSnap) {
                                      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                                      stream: FirebaseFirestore.instance.collection('pharmacies').snapshots(),
                                      builder: (context, snapshot) {
                                        // Map uid → user data pour enrichir les noms
                                        final Map<String, Map<String, dynamic>> usersMap = {};
                                        for (final u in usersSnap.data?.docs ?? []) {
                                          usersMap[u.id] = u.data();
                                        }

                                        String _bestName(String docId, Map<String, dynamic> d) {
                                          String pick(Map<String, dynamic> m) =>
                                              (m['name'] as String?)?.trim().isNotEmpty == true ? (m['name'] as String).trim() :
                                              (m['pharmacy_name'] as String?)?.trim().isNotEmpty == true ? (m['pharmacy_name'] as String).trim() :
                                              (m['display_name'] as String?)?.trim().isNotEmpty == true ? (m['display_name'] as String).trim() :
                                              (m['nom'] as String?)?.trim().isNotEmpty == true ? (m['nom'] as String).trim() : '';
                                          final n = pick(d);
                                          final u = usersMap[docId] ?? {};
                                          final uName = pick(u);
                                          if (n.isNotEmpty && n.toLowerCase() != 'pharmacie') return n;
                                          if (uName.isNotEmpty) return uName;
                                          return n;
                                        }

                                        final List<Map<String, dynamic>> allPharmacies = [];
                                        // Depuis pharmacies collection
                                        if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                                          for (final doc in snapshot.data!.docs) {
                                            if (doc.id.startsWith('pharma_')) continue;
                                            final d = doc.data();
                                            if (!PharmacyDirectoryService.isListed(d)) continue;
                                            final name = _bestName(doc.id, d);
                                            final item = Map<String, dynamic>.from(d);
                                            item['id'] = doc.id;
                                            if (name.isNotEmpty) item['name'] = name;
                                            final u = usersMap[doc.id];
                                            if (u != null) {
                                              item['city'] ??= u['city'] ?? u['ville'];
                                              item['address'] ??= u['address'] ?? u['city'] ?? u['ville'];
                                            }
                                            allPharmacies.add(item);
                                          }
                                        }
                                        // Depuis users pharmacie (si pas déjà dans pharmacies)
                                        final existingIds = allPharmacies.map((p) => p['id'] as String).toSet();
                                        for (final u in usersSnap.data?.docs ?? []) {
                                          if (existingIds.contains(u.id)) continue;
                                          final d = Map<String, dynamic>.from(u.data());
                                          final name = _bestName(u.id, d);
                                          if (name.isEmpty) continue;
                                          d['id'] = u.id;
                                          d['name'] = name;
                                          allPharmacies.add(d);
                                        }

                                        final searchText = _model.textController?.text.trim().toLowerCase() ?? '';
                                       final _selPCity = FFAppState().selectedCity;
                                        final filteredDocs = allPharmacies.where((p) {
                                          if (_selPCity.isNotEmpty && _selPCity != 'Toutes') {
                                            final c = ((p['city'] as String?) ?? (p['ville'] as String?) ?? '').toLowerCase().replaceAll('-', ' ').trim();
                                            final q = _selPCity.toLowerCase().replaceAll('-', ' ').trim();
                                            if (c.isNotEmpty && !c.contains(q) && !q.contains(c.split(',').first.trim())) return false;
                                          }
                                          if (searchText.isNotEmpty) {
                                            final name = (p['name'] as String? ?? '').toLowerCase();
                                            final city = (p['city'] as String? ?? '').toLowerCase();
                                            final address = (p['address'] as String? ?? '').toLowerCase();
                                            if (!name.contains(searchText) && !city.contains(searchText) && !address.contains(searchText)) return false;
                                          }
                                          return true;
                                        }).toList();

                                       if (filteredDocs.isEmpty) {
                                         return Center(
                                           child: Padding(
                                             padding: EdgeInsets.symmetric(vertical: 40.0, horizontal: 20.0),
                                             child: Column(
                                               mainAxisSize: MainAxisSize.min,
                                               children: [
                                                 Icon(Icons.search_off_rounded, size: 56.0, color: Color(0xFF00A884)),
                                                 SizedBox(height: 12.0),
                                                 Text(
                                                   AppI18n.instance.t('no_pharma_found') + searchText + '"',
                                                   textAlign: TextAlign.center,
                                                   style: FlutterFlowTheme.of(context).titleMedium.override(
                                                     font: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                                                   ),
                                                 ),
                                                 SizedBox(height: 6.0),
                                                 Text(
                                                   AppI18n.instance.t('try_other_keyword'),
                                                   textAlign: TextAlign.center,
                                                   style: FlutterFlowTheme.of(context).labelMedium,
                                                 ),
                                               ],
                                             ),
                                           ),
                                         );
                                       }

                                       return Column(
                                         mainAxisSize: MainAxisSize.min,
                                         children: filteredDocs.map((p) {
                                           final docId = (p['id'] as String?) ?? 'pharma_centrale';
                                           final name = (p['name'] as String?)?.trim() ?? 'Pharmacie';
                                           final address = (p['address'] as String?) ?? (p['city'] as String?) ?? 'Brazzaville';
                                           final hours = (p['guard_hours'] as String?) ?? (p['hours'] as String?) ?? '08h - 20h';
                                           final isGuard = (p['is_guard'] as bool?) ?? false;
                                           final photoUrl = (p['photo_url'] as String?) ?? (p['cover'] as String?) ?? '';
                                           final phone = (p['phone_number'] as String?) ?? (p['phone'] as String?) ?? '+242 06 719 9098';

                                           return Align(
                                             alignment: AlignmentDirectional(0.0, -1.0),
                                             child: InkWell(
                                               splashColor: Colors.transparent,
                                               focusColor: Colors.transparent,
                                               hoverColor: Colors.transparent,
                                               highlightColor: Colors.transparent,
                                               onTap: () async {
                                                 context.pushNamed(
                                                   PharmaViewWidget.routeName,
                                                   queryParameters: {
                                                     'pharmacyId': docId,
                                                     'name': name,
                                                     'address': address,
                                                     'phone': phone,
                                                     'hours': hours,
                                                     'isGuard': isGuard.toString(),
                                                     'photoUrl': photoUrl,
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
                                                   height: 84.0,
                                                   decoration: BoxDecoration(
                                                     color: FlutterFlowTheme.of(context).secondaryBackground,
                                                     borderRadius: BorderRadius.circular(12.0),
                                                     border: Border.all(
                                                       color: isGuard ? Color(0xFF00A884).withOpacity(0.3) : FlutterFlowTheme.of(context).alternate,
                                                       width: isGuard ? 1.5 : 1.0,
                                                     ),
                                                   ),
                                                   child: Padding(
                                                     padding: EdgeInsets.all(10.0),
                                                     child: Row(
                                                       children: [
                                                         Container(
                                                           width: 52.0,
                                                           height: 52.0,
                                                           decoration: BoxDecoration(
                                                             color: Color(0x2219BF82),
                                                             borderRadius: BorderRadius.circular(12.0),
                                                           ),
                                                           child: photoUrl.isNotEmpty
                                                               ? ClipRRect(
                                                                   borderRadius: BorderRadius.circular(12.0),
                                                                   child: Image.network(
                                                                     photoUrl,
                                                                     fit: BoxFit.cover,
                                                                     errorBuilder: (ctx, err, stack) => Icon(Icons.local_pharmacy_rounded, color: Color(0xFF00A884), size: 28.0),
                                                                   ),
                                                                 )
                                                               : Icon(Icons.local_pharmacy_rounded, color: Color(0xFF00A884), size: 28.0),
                                                         ),
                                                         SizedBox(width: 12.0),
                                                         Expanded(
                                                           child: Column(
                                                             mainAxisAlignment: MainAxisAlignment.center,
                                                             crossAxisAlignment: CrossAxisAlignment.start,
                                                             children: [
                                                               Row(
                                                                 children: [
                                                                   Expanded(
                                                                     child: Text(
                                                                       name,
                                                                       maxLines: 1,
                                                                       overflow: TextOverflow.ellipsis,
                                                                       style: FlutterFlowTheme.of(context).labelLarge.override(
                                                                         font: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                                                                         color: FlutterFlowTheme.of(context).primaryText,
                                                                         fontSize: 14.0,
                                                                       ),
                                                                     ),
                                                                   ),
                                                                   Icon(Icons.verified_rounded, color: Color(0xFF00A884), size: 16.0),
                                                                 ],
                                                               ),
                                                               SizedBox(height: 4.0),
                                                               Row(
                                                                 children: [
                                                                   Container(
                                                                     decoration: BoxDecoration(
                                                                       color: isGuard ? Color(0x2319BF82) : Color(0x23D2BB39),
                                                                       borderRadius: BorderRadius.circular(6.0),
                                                                     ),
                                                                     padding: EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
                                                                     child: Text(
                                                                       isGuard ? AppI18n.instance.t('guard_24h') : address,
                                                                       style: FlutterFlowTheme.of(context).bodyMedium.override(
                                                                         font: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                                                                         color: isGuard ? Color(0xFF00A884) : Color(0xFFB8A600),
                                                                         fontSize: 10.0,
                                                                       ),
                                                                     ),
                                                                   ),
                                                                   SizedBox(width: 6.0),
                                                                   Text('•', style: TextStyle(color: FlutterFlowTheme.of(context).secondaryText)),
                                                                   SizedBox(width: 6.0),
                                                                   Expanded(
                                                                     child: Text(
                                                                       hours,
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
                                                             ],
                                                           ),
                                                         ),
                                                         // Bouton d'appel rapide
                                                         IconButton3D(
                                                           icon: Icon(Icons.phone_rounded, color: Color(0xFF007560), size: 20.0),
                                                           tooltip: AppI18n.instance.t('call_tooltip'),
                                                           onPressed: () async {
                                                             await launchURL('tel:' + phone);
                                                           },
                                                         ),
                                                         // Bouton Message interne
                                                          IconButton3D(
                                                            icon: Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFF007560), size: 20.0),
                                                            tooltip: AppI18n.instance.t('message_tooltip'),
                                                            onPressed: () async {
                                                              openChat(
                                                                context,
                                                                otherUserId: docId,
                                                                otherUserName: name,
                                                                otherUserRole: 'pharmacie',
                                                              );
                                                            },
                                                          ),
                                                       ],
                                                     ),
                                                   ),
                                                 ),
                                               ),
                                             ),
                                           );
                                         }).toList().divide(SizedBox(height: 14.0)),
                                       );
                                     },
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
