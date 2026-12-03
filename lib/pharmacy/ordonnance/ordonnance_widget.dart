import '/auth/role_guard.dart';
import '/backend/pharmacy_delivery_service.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/components/header_waves_background.dart';
import '/index.dart';
import '/pharmacy/pharmacy_orders/pharmacy_orders_widget.dart';
import '/pharmacy/pharma_wallet/pharma_wallet_widget.dart';
import '/components/nav_bar_pharma_widget.dart';
import '/components/pharma_card_widget.dart';
import '/flutter_flow/flutter_flow_choice_chips.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/app_i18n.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/flutter_flow/form_field_controller.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'ordonnance_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/prescription_service.dart';
import '/patient/prescription_view_modal.dart';
import '/pharmacy/pharmacy_prescription_processing_sheet.dart';
export 'ordonnance_model.dart';

class OrdonnanceWidget extends StatefulWidget {
  const OrdonnanceWidget({super.key});

  static String routeName = 'Ordonnance';
  static String routePath = '/ordonnance';

  @override
  State<OrdonnanceWidget> createState() => _OrdonnanceWidgetState();
}

class _OrdonnanceWidgetState extends State<OrdonnanceWidget> {
  late OrdonnanceModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  String _selectedPeriod = 'tout'; // 'tout', 'jour', 'semaine', 'mois', 'annee'
  String _selectedStatusTab = 'nouvelles'; // 'nouvelles', 'en_preparation', 'livrees', 'non_recuperees', 'annulees', 'toutes'

  Stream<QuerySnapshot<Map<String, dynamic>>>? _ordersStream;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _prescriptionsStream;

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => OrdonnanceModel());
    if (currentUserUid.isNotEmpty) {
      _ordersStream = FirebaseFirestore.instance.collection('orders').where('pharmacy_id', isEqualTo: currentUserUid).snapshots();
    }
    _prescriptionsStream = FirebaseFirestore.instance.collection('prescriptions').where('pharmacy_uid', isEqualTo: currentUserUid).snapshots();

    _model.textController ??= TextEditingController();
    _model.textFieldFocusNode ??= FocusNode();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      safeSetState(() {});
      // Garde-fou : cet espace est reserve aux comptes pharmacies.
      await guardRole(context, 'pharmacie');
    });
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppI18n.instance,
      builder: (context, _) => _buildPage(context),
    );
  }

  Widget _buildPage(BuildContext context) {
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
                          'assets/images/5987354.png',
                          width: 35.0,
                          height: 35.0,
                          fit: BoxFit.contain,
                        ),
                        Text(
                          AppI18n.instance.t('ph_rx_page_title'),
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
                    PopupMenuButton<String>(
                      icon: Icon(
                        Icons.more_vert_sharp,
                        color: FlutterFlowTheme.of(context).alternate,
                        size: 24.0,
                      ),
                      onSelected: (value) {
                        if (value == 'refresh') {
                          safeSetState(() {});
                        } else if (value == 'orders') {
                          context.pushNamed(PharmacyOrdersWidget.routeName);
                        } else if (value == 'scanner') {
                          context.pushNamed(BarcodeScannerWidget.routeName);
                        } else if (value == 'wallet') {
                          context.pushNamed(PharmaWalletWidget.routeName);
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'refresh',
                          child: Row(
                            children: [
                              const Icon(Icons.refresh_rounded, size: 18, color: Color(0xFF007560)),
                              const SizedBox(width: 8),
                              Text('Actualiser', style: GoogleFonts.outfit()),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'orders',
                          child: Row(
                            children: [
                              const Icon(Icons.shopping_bag_outlined, size: 18, color: Color(0xFF007560)),
                              const SizedBox(width: 8),
                              Text('Gestion Commandes', style: GoogleFonts.outfit()),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'scanner',
                          child: Row(
                            children: [
                              const Icon(Icons.qr_code_scanner_rounded, size: 18, color: Color(0xFF007560)),
                              const SizedBox(width: 8),
                              Text('Scanner QR', style: GoogleFonts.outfit()),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'wallet',
                          child: Row(
                            children: [
                              const Icon(Icons.point_of_sale_rounded, size: 18, color: Color(0xFF007560)),
                              const SizedBox(width: 8),
                              Text(AppI18n.instance.t('ph_wallet_title'), style: GoogleFonts.outfit()),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Text(
                  AppI18n.instance.t('ph_rx_page_subtitle'),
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
                                decoration: InputDecoration(
                                  isDense: true,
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
                                  hintText: AppI18n.instance.t('ph_rx_search_hint'),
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
                          InkWell(
                            onTap: () {
                              FocusScope.of(context).unfocus();
                              safeSetState(() {});
                            },
                            child: Icon(
                              Icons.search_rounded,
                              color: FlutterFlowTheme.of(context).primary,
                              size: 24.0,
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
                  child: SingleChildScrollView(
                    primary: false,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      12.0,
                      12.0,
                      12.0,
                      MediaQuery.of(context).padding.bottom + 110.0,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                                    Text(
                                      AppI18n.instance.t('ph_rx_list_header'),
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
                                    // ── RACCOURCI DIRECT COMMANDES PRODUITS EN ATTENTE ──
                                    if (currentUserUid.isNotEmpty && _ordersStream != null)
                                      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                                        stream: _ordersStream,
                                        builder: (context, ordersSnap) {
                                          final allOrders = ordersSnap.data?.docs ?? [];
                                          final pendingOrders = allOrders
                                              .where((d) => (d.data()['status'] as String? ?? 'pending') == 'pending')
                                              .length;
                                          return InkWell(
                                            borderRadius: BorderRadius.circular(12),
                                            onTap: () => context.pushNamed(PharmacyOrdersWidget.routeName),
                                            child: Container(
                                              width: double.infinity,
                                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                              decoration: BoxDecoration(
                                                color: pendingOrders > 0
                                                    ? const Color(0xFFFFF3E0)
                                                    : const Color(0xFFE8F5F1),
                                                borderRadius: BorderRadius.circular(12),
                                                border: Border.all(
                                                  color: pendingOrders > 0
                                                      ? const Color(0xFFFFB74D)
                                                      : const Color(0xFF007560).withOpacity(0.3),
                                                ),
                                              ),
                                              child: Row(
                                                children: [
                                                  Icon(
                                                    Icons.shopping_bag_rounded,
                                                    color: pendingOrders > 0
                                                        ? const Color(0xFFE65100)
                                                        : const Color(0xFF007560),
                                                    size: 20,
                                                  ),
                                                  const SizedBox(width: 10),
                                                  Expanded(
                                                    child: Text(
                                                      pendingOrders > 0
                                                          ? '$pendingOrders ${AppI18n.instance.t('ph_product_orders_pending')}'
                                                          : '${AppI18n.instance.t('ph_product_orders')} (${allOrders.length})',
                                                      style: GoogleFonts.outfit(
                                                        fontWeight: FontWeight.w600,
                                                        fontSize: 13,
                                                        color: pendingOrders > 0
                                                            ? const Color(0xFFE65100)
                                                            : const Color(0xFF007560),
                                                      ),
                                                    ),
                                                  ),
                                                  const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF007560)),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    // ── FILTRE PÉRIODE : TOUT / AUJOURD'HUI / SEMAINE / MOIS / ANNÉE ──
                                    _buildPeriodFilterBar(),
                                    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                                      stream: _prescriptionsStream ?? FirebaseFirestore.instance.collection('prescriptions').where('pharmacy_uid', isEqualTo: currentUserUid).snapshots(),
                                      builder: (context, snapshot) {
                                        if (snapshot.hasError) {
                                          return Center(
                                            child: Padding(
                                              padding: EdgeInsets.all(24.0),
                                              child: Text(
                                                'Erreur de chargement des ordonnances',
                                                style: FlutterFlowTheme.of(context).bodyMedium,
                                              ),
                                            ),
                                          );
                                        }
                                        if (!snapshot.hasData) {
                                          return Center(
                                            child: Padding(
                                              padding: EdgeInsets.all(32.0),
                                              child: CircularProgressIndicator(
                                                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF0F8A7E)),
                                              ),
                                            ),
                                          );
                                        }

                                        final now = DateTime.now();
                                        final docs = snapshot.data!.docs;
                                        final queryText = _model.textController?.text.toLowerCase().trim() ?? '';

                                        // Filtrage par pharmacie + période + recherche
                                        final baseDocs = docs.where((doc) {
                                          final data = doc.data();
                                          final pharmacyUid = (data['pharmacy_uid'] ??
                                                  data['pharmacy_id'] ??
                                                  data['pharmacyId'] ??
                                                  '')
                                              .toString();

                                          // Filtrage strict : ordonnance doit appartenir à CETTE pharmacie
                                          if (currentUserUid.isEmpty || pharmacyUid != currentUserUid) return false;

                                          // Filtre par période : on utilise la date d'activité la plus récente
                                          // (updated_at si disponible) pour inclure les livrées/annulées aujourd'hui
                                          if (_selectedPeriod != 'tout') {
                                            final dt = _parseActivityDate(data);
                                            if (!_isInSelectedPeriod(dt, now)) return false;
                                          }

                                          if (queryText.isNotEmpty) {
                                            final patName = (data['patient_name'] as String? ?? '').toLowerCase();
                                            final docName = (data['doctor_name'] as String? ?? '').toLowerCase();
                                            final patId = (data['patient_id'] as String? ?? '').toLowerCase();
                                            if (!patName.contains(queryText) && !docName.contains(queryText) && !patId.contains(queryText)) {
                                              return false;
                                            }
                                          }
                                          return true;
                                        }).toList()
                                          ..sort((a, b) {
                                            final da = _parseDate(a.data());
                                            final db = _parseDate(b.data());
                                            if (da == null && db == null) return 0;
                                            if (da == null) return 1;
                                            if (db == null) return -1;
                                            return db.compareTo(da);
                                          });

                                        // Compteurs par statut sur la période sélectionnée
                                        final counts = <String, int>{
                                          'nouvelles': 0,
                                          'en_preparation': 0,
                                          'livrees': 0,
                                          'non_recuperees': 0,
                                          'annulees': 0,
                                          'toutes': baseDocs.length,
                                        };
                                        for (final doc in baseDocs) {
                                          final st = ((doc.data()['status'] as String?) ?? 'active').toLowerCase().trim();
                                          for (final key in ['nouvelles', 'en_preparation', 'livrees', 'non_recuperees', 'annulees']) {
                                            if (_matchesStatusTab(st, key)) {
                                              counts[key] = (counts[key] ?? 0) + 1;
                                            }
                                          }
                                        }

                                        final filtered = baseDocs.where((doc) {
                                          final st = ((doc.data()['status'] as String?) ?? 'active').toLowerCase().trim();
                                          return _matchesStatusTab(st, _selectedStatusTab);
                                        }).toList();

                                        return Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            _buildStatusChips(counts),
                                            const SizedBox(height: 14),
                                            if (filtered.isEmpty)
                                              Center(
                                                child: Padding(
                                                  padding: EdgeInsets.symmetric(vertical: 40.0, horizontal: 20.0),
                                                  child: Column(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Icon(Icons.receipt_long_outlined, size: 54.0, color: Color(0xFF0F8A7E)),
                                                      SizedBox(height: 12.0),
                                                      Text(
                                                        _emptyTitleForTab(_selectedStatusTab),
                                                        textAlign: TextAlign.center,
                                                        style: GoogleFonts.outfit(fontSize: 16.0, fontWeight: FontWeight.bold),
                                                      ),
                                                      SizedBox(height: 6.0),
                                                      Text(
                                                        AppI18n.instance.t('ph_empty_filter_hint'),
                                                        textAlign: TextAlign.center,
                                                        style: FlutterFlowTheme.of(context).labelMedium,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              )
                                            else
                                              Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: filtered.map((doc) {
                                                  final data = doc.data();
                                                  final prescriptionId = doc.id;
                                                  final docName = (data['doctor_name'] as String?) ?? 'Médecin Prescripteur';
                                                  final docSpecialty = (data['doctor_specialty'] as String?) ?? 'Généraliste';
                                                  final patId = (data['patient_id'] as String?) ?? '';
                                                  final status = ((data['status'] as String?) ?? 'sent_to_pharmacy').toLowerCase().trim();
                                                  final meds = (data['medications'] as List<dynamic>?) ?? [];
                                                  final medCount = meds.length;
                                                  final firstMedName = meds.isNotEmpty && meds[0] is Map
                                                      ? (meds[0]['name'] as String? ?? 'Médicament')
                                                      : 'Médicaments prescrits';
                                                  final rawDelType = (data['delivery_type'] as String?) ?? '';
                                                  final rawDelMode = (data['delivery_mode'] as String?) ?? '';
                                                  final rawDel = rawDelType.isNotEmpty ? rawDelType : (rawDelMode.isNotEmpty ? rawDelMode : 'pickup');
                                                  final patPhone = (data['patient_phone'] as String?)?.isNotEmpty == true
                                                      ? (data['patient_phone'] as String)
                                                      : ((data['delivery_phone'] as String?)?.isNotEmpty == true
                                                          ? (data['delivery_phone'] as String)
                                                          : '+242 06 719 9098');
                                                  final riderName = (data['delivery_person_name'] as String?) ?? '';
                                                  final riderPhone = (data['delivery_person_phone'] as String?) ?? '';
                                                  final paymentMethod = (data['payment_method'] ?? data['payment_mode'] ?? '').toString();
                                                  final payLower = paymentMethod.toLowerCase();
                                                  // Détection paiement caisse : 'Chez le caissier', 'Paiement en pharmacie', 'cashier', etc.
                                                  final isCashierPay = payLower.contains('pharmacie') ||
                                                      payLower.contains('caiss') ||
                                                      payLower.contains('chez le') ||
                                                      payLower == 'cashier';
                                                  // Si delivery_mode/delivery_type = 'pickup' → retrait même sans isCashierPay
                                                  final isPickupMode = rawDel == 'pickup' || rawDelMode == 'pickup' || rawDelType == 'pickup';
                                                  final deliveryType = (rawDel == 'delivery' && !isCashierPay && !isPickupMode) ? 'delivery' : 'pickup';
                                                  // Calcul du prix total : total_price > total_amount > somme medications[].price
                                                  final rawTotalPrice = data['total_price'] ?? data['total_amount'];
                                                  // Si pas de total global, somme les prix de chaque médicament
                                                  final medsForPrice = (data['medications'] as List<dynamic>?) ?? [];
                                                  final computedMedPrice = medsForPrice.fold<double>(0.0, (sum, m) {
                                                    if (m is Map) {
                                                      final p = m['price'] ?? m['unit_price'] ?? m['prix'] ?? 0;
                                                      final q = m['quantity'] ?? m['qty'] ?? 1;
                                                      final pVal = double.tryParse(p.toString().replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0.0;
                                                      final qVal = double.tryParse(q.toString().replaceAll(RegExp(r'[^0-9.]'), '')) ?? 1.0;
                                                      return sum + pVal * qVal;
                                                    }
                                                    return sum;
                                                  });
                                                  final totalPrice = rawTotalPrice ?? (computedMedPrice > 0 ? computedMedPrice.toInt() : null);
                                                  final notes = (data['notes'] as String?) ?? '';
                                                  final availMeds = (data['available_medications'] as List<dynamic>?)
                                                          ?.map((e) => e.toString())
                                                          .toList() ??
                                                      <String>[];
                                                  final dt = _parseDate(data);
                                                  final dateLabel = dt != null
                                                      ? '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} • ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}'
                                                      : '';

                                                  final badge = _statusBadgeInfo(status);

                                                  String statusLabel = deliveryType == 'delivery'
                                                      ? AppI18n.instance.t('ph_btn_step1_delivery')
                                                      : AppI18n.instance.t('ph_btn_step1_pickup');
                                                  Color btnColor = Color(0xFF0F8A7E);
                                                  if (status == 'in_preparation' || status == 'preparing') {
                                                    statusLabel = deliveryType == 'delivery'
                                                        ? AppI18n.instance.t('ph_btn_step2_delivery')
                                                        : AppI18n.instance.t('ph_btn_step2_pickup');
                                                    btnColor = deliveryType == 'delivery' ? Color(0xFFD97706) : Color(0xFF0F8A7E);
                                                  } else if (status == 'ready' || status == 'out_for_delivery') {
                                                    statusLabel = deliveryType == 'delivery'
                                                        ? AppI18n.instance.t('ph_btn_step3_delivery')
                                                        : AppI18n.instance.t('ph_btn_step3_pickup');
                                                    btnColor = Color(0xFF00A884);
                                                  }

                                                  final isClosed = status == 'delivered' ||
                                                      status == 'livré' ||
                                                      status == 'livrée' ||
                                                      status == 'completed' ||
                                                      status == 'cancelled' ||
                                                      status == 'canceled' ||
                                                      status == 'annulé' ||
                                                      status == 'annulée' ||
                                                      status == 'refused';

                                                  return Container(
                                                    width: double.infinity,
                                                    margin: const EdgeInsets.only(bottom: 14.0),
                                                    decoration: BoxDecoration(
                                                      color: FlutterFlowTheme.of(context).secondaryBackground,
                                                      borderRadius: BorderRadius.circular(14.0),
                                                      border: Border.all(color: FlutterFlowTheme.of(context).alternate),
                                                    ),
                                                    child: Padding(
                                                      padding: EdgeInsets.all(14.0),
                                                      child: Column(
                                                        crossAxisAlignment: CrossAxisAlignment.start,
                                                        children: [
                                                          Row(
                                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                            children: [
                                                              Expanded(
                                                                child: Row(
                                                                  children: [
                                                                    Container(
                                                                      width: 42,
                                                                      height: 42,
                                                                      decoration: BoxDecoration(
                                                                        color: Color(0xFFEEF2FF),
                                                                        borderRadius: BorderRadius.circular(8),
                                                                      ),
                                                                      child: Icon(Icons.medication, color: Color(0xFF0F8A7E), size: 24),
                                                                    ),
                                                                    SizedBox(width: 10),
                                                                    Expanded(
                                                                      child: Column(
                                                                        crossAxisAlignment: CrossAxisAlignment.start,
                                                                        children: [
                                                                          Text(
                                                                            firstMedName + (medCount > 1 ? ' + ${medCount - 1} autre(s)' : ''),
                                                                            style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15),
                                                                            maxLines: 1,
                                                                            overflow: TextOverflow.ellipsis,
                                                                          ),
                                                                          Row(
                                                                            children: [
                                                                              Icon(Icons.qr_code_2_rounded, size: 14, color: Color(0xFF00A884)),
                                                                              SizedBox(width: 4),
                                                                              Expanded(
                                                                                child: Text(
                                                                                  'Patient : ████████ (Masqué par QR) ${patId.isNotEmpty ? "• $patId" : ""}',
                                                                                  style: GoogleFonts.outfit(color: Colors.grey.shade600, fontSize: 12),
                                                                                  maxLines: 1,
                                                                                  overflow: TextOverflow.ellipsis,
                                                                                ),
                                                                              ),
                                                                            ],
                                                                          ),
                                                                        ],
                                                                      ),
                                                                    ),
                                                                  ],
                                                                ),
                                                              ),
                                                              SizedBox(width: 8),
                                                              Column(
                                                                crossAxisAlignment: CrossAxisAlignment.end,
                                                                children: [
                                                                  Container(
                                                                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                                    decoration: BoxDecoration(
                                                                      color: deliveryType == 'delivery' ? Color(0xFFFFF3E0) : Color(0xFFE8F5E9),
                                                                      borderRadius: BorderRadius.circular(6),
                                                                    ),
                                                                    child: Text(
                                                                      deliveryType == 'delivery' ? AppI18n.instance.t('ph_type_delivery') : AppI18n.instance.t('ph_type_pickup'),
                                                                      style: GoogleFonts.outfit(
                                                                        fontSize: 11,
                                                                        fontWeight: FontWeight.bold,
                                                                        color: deliveryType == 'delivery' ? Colors.orange.shade900 : const Color(0xFF007560),
                                                                      ),
                                                                    ),
                                                                  ),
                                                                  const SizedBox(height: 4),
                                                                  Container(
                                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                                    decoration: BoxDecoration(
                                                                      color: (badge['color'] as Color).withOpacity(0.12),
                                                                      borderRadius: BorderRadius.circular(6),
                                                                    ),
                                                                    child: Text(
                                                                      badge['label'] as String,
                                                                      style: GoogleFonts.outfit(
                                                                        fontSize: 10.5,
                                                                        fontWeight: FontWeight.bold,
                                                                        color: badge['color'] as Color,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ],
                                                          ),
                                                          if (dateLabel.isNotEmpty) ...[
                                                            const SizedBox(height: 6),
                                                            Text(
                                                              'Reçue le $dateLabel',
                                                              style: GoogleFonts.outfit(fontSize: 11, color: Colors.grey.shade600),
                                                            ),
                                                          ],
                                                          // ── TOUS LES ÉLÉMENTS DE L'ORDONNANCE ──
                                                          if (meds.isNotEmpty) ...[
                                                            const SizedBox(height: 8),
                                                            Container(
                                                              width: double.infinity,
                                                              padding: const EdgeInsets.all(10),
                                                              decoration: BoxDecoration(
                                                                color: const Color(0xFFF8FAFC),
                                                                borderRadius: BorderRadius.circular(10),
                                                                border: Border.all(color: const Color(0xFFE2E8F0)),
                                                              ),
                                                              child: Column(
                                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                                children: [
                                                                  Text(
                                                                    'Éléments de l\'ordonnance (${meds.length}) :',
                                                                    style: GoogleFonts.outfit(fontSize: 11.5, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A)),
                                                                  ),
                                                                  const SizedBox(height: 6),
                                                                  ...meds.asMap().entries.map((entry) {
                                                                    final m = entry.value;
                                                                    final mName = m is Map ? (m['name'] ?? 'Médicament').toString() : m.toString();
                                                                    final mDosage = m is Map ? (m['dosage'] ?? '').toString() : '';
                                                                    final mDur = m is Map ? (m['duration'] ?? '').toString() : '';
                                                                    final isCheckedAvail = availMeds.isEmpty || availMeds.contains(mName);
                                                                    return Padding(
                                                                      padding: const EdgeInsets.only(bottom: 4),
                                                                      child: Row(
                                                                        crossAxisAlignment: CrossAxisAlignment.start,
                                                                        children: [
                                                                          Icon(
                                                                            availMeds.isNotEmpty
                                                                                ? (isCheckedAvail ? Icons.check_circle_rounded : Icons.cancel_rounded)
                                                                                : Icons.medication_liquid_rounded,
                                                                            size: 14,
                                                                            color: availMeds.isNotEmpty
                                                                                ? (isCheckedAvail ? const Color(0xFF00A884) : const Color(0xFFE53935))
                                                                                : const Color(0xFF0F8A7E),
                                                                          ),
                                                                          const SizedBox(width: 6),
                                                                          Expanded(
                                                                            child: Text(
                                                                              '$mName${mDosage.isNotEmpty ? " • $mDosage" : ""}${mDur.isNotEmpty ? " ($mDur)" : ""}',
                                                                              style: GoogleFonts.outfit(
                                                                                fontSize: 12,
                                                                                fontWeight: FontWeight.w500,
                                                                                color: const Color(0xFF334155),
                                                                              ),
                                                                            ),
                                                                          ),
                                                                        ],
                                                                      ),
                                                                    );
                                                                  }),
                                                                  if (notes.trim().isNotEmpty) ...[
                                                                    const SizedBox(height: 4),
                                                                    Text(
                                                                      'Note : $notes',
                                                                      style: GoogleFonts.outfit(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.grey.shade600),
                                                                    ),
                                                                  ],
                                                                ],
                                                              ),
                                                            ),
                                                          ],
                                                          if (paymentMethod.isNotEmpty || (totalPrice != null && totalPrice.toString() != '0')) ...[
                                                            const SizedBox(height: 6),
                                                            Row(
                                                              children: [
                                                                const Icon(Icons.payments_rounded, size: 14, color: Color(0xFF007560)),
                                                                const SizedBox(width: 6),
                                                                Expanded(
                                                                  child: Text(
                                                                    'Paiement : ${paymentMethod.isNotEmpty ? paymentMethod : "Non défini"}${totalPrice != null && totalPrice.toString() != "0" ? " • $totalPrice FCFA" : ""}',
                                                                    style: GoogleFonts.outfit(fontSize: 11.5, fontWeight: FontWeight.w600, color: const Color(0xFF007560)),
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ],
                                                          const SizedBox(height: 8),
                                                          // ── INFOS ESSENTIELLES COMPACTES (MÉDECIN + APPEL) ──
                                                          Row(
                                                            children: [
                                                              Expanded(
                                                                child: Text(
                                                                  data['verified'] == false
                                                                      ? '⚠️ Ordonnance NON VÉRIFIÉE : contrôlez l\'original • $patPhone'
                                                                      : 'Dr. $docName • $patPhone',
                                                                  style: GoogleFonts.outfit(fontSize: 12, color: Colors.blueGrey),
                                                                  maxLines: 1,
                                                                  overflow: TextOverflow.ellipsis,
                                                                ),
                                                              ),
                                                              const SizedBox(width: 6),
                                                              InkWell(
                                                                onTap: () { final cleanPat = patPhone.replaceAll(RegExp(r'[^0-9+]'), ''); launchURL('tel:' + cleanPat); },
                                                                child: Container(
                                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                                  decoration: BoxDecoration(
                                                                    color: const Color(0xFF0F8A7E),
                                                                    borderRadius: BorderRadius.circular(6),
                                                                  ),
                                                                  child: Row(
                                                                    children: [
                                                                      const Icon(Icons.call, size: 11, color: Colors.white),
                                                                      const SizedBox(width: 4),
                                                                      Text('Patient', style: GoogleFonts.outfit(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
                                                                    ],
                                                                  ),
                                                                ),
                                                              ),
                                                              if (riderPhone.isNotEmpty) ...[
                                                                const SizedBox(width: 6),
                                                                InkWell(
                                                                  onTap: () { final cleanRider = riderPhone.replaceAll(RegExp(r'[^0-9+]'), ''); launchURL('tel:' + cleanRider); },
                                                                  child: Container(
                                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                                    decoration: BoxDecoration(
                                                                      color: const Color(0xFFD97706),
                                                                      borderRadius: BorderRadius.circular(6),
                                                                    ),
                                                                    child: Row(
                                                                      children: [
                                                                        const Icon(Icons.two_wheeler, size: 11, color: Colors.white),
                                                                        const SizedBox(width: 4),
                                                                        Text('Livreur', style: GoogleFonts.outfit(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                ),
                                                              ],
                                                            ],
                                                          ),
                                                          const SizedBox(height: 10),
                                                          if (!isClosed) ...[
                                                            Row(
                                                              children: [
                                                                Expanded(
                                                                  child: InkWell(
                                                                    onTap: () {
                                                                      if (deliveryType != 'delivery' &&
                                                                          (status == 'in_preparation' ||
                                                                              status == 'preparing' ||
                                                                              status == 'ready')) {
                                                                        final medNames = availMeds.isNotEmpty
                                                                            ? availMeds.join(', ')
                                                                            : meds
                                                                                .map((m) => m is Map ? (m['name'] ?? '').toString() : m.toString())
                                                                                .where((s) => s.isNotEmpty)
                                                                                .join(', ');
                                                                        // Prix: totalPrice déjà calculé (total_price / total_amount / somme meds)
                                                                        final rawPriceStr = (totalPrice ?? '').toString().replaceAll(RegExp(r'[^0-9.]'), '');
                                                                        // Supprimer le .0 inutile
                                                                        final priceVal = rawPriceStr.endsWith('.0') ? rawPriceStr.replaceAll('.0', '') : rawPriceStr;
                                                                        PharmaWalletWidget.showDirectSaleModal(
                                                                          context,
                                                                          initialProductName: medNames.isNotEmpty ? medNames : 'Ordonnance médicale',
                                                                          initialPrice: priceVal,
                                                                          initialQuantity: 1,
                                                                          initialClientName: (data['patient_name'] ?? 'Patient').toString(),
                                                                          initialPaymentMethod: paymentMethod,
                                                                          prescriptionId: prescriptionId,
                                                                        );
                                                                      } else {
                                                                        PharmacyPrescriptionProcessingSheet.show(
                                                                          context,
                                                                          prescriptionData: data,
                                                                          prescriptionId: prescriptionId,
                                                                        );
                                                                      }
                                                                    },
                                                                    child: Container(
                                                                      height: 40,
                                                                      decoration: BoxDecoration(
                                                                        color: btnColor,
                                                                        borderRadius: BorderRadius.circular(8),
                                                                      ),
                                                                      alignment: Alignment.center,
                                                                      child: Text(
                                                                        statusLabel,
                                                                        style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ),
                                                                if (deliveryType == 'delivery' && riderName.isEmpty) ...[
                                                                  const SizedBox(width: 8),
                                                                  OutlinedButton3D.icon(
                                                                    onPressed: () => _showAvailableLivreursSheet(
                                                                      context,
                                                                      prescriptionId: prescriptionId,
                                                                      data: data,
                                                                    ),
                                                                    icon: const Icon(Icons.two_wheeler_rounded, size: 16),
                                                                    label: Text(
                                                                      'Livreur',
                                                                      style: GoogleFonts.outfit(fontSize: 11.5, fontWeight: FontWeight.bold),
                                                                    ),
                                                                    style: OutlinedButton.styleFrom(
                                                                      foregroundColor: const Color(0xFF007560),
                                                                      side: const BorderSide(color: Color(0xFF007560)),
                                                                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                                                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                                    ),
                                                                  ),
                                                                ],
                                                                const SizedBox(width: 4),
                                                                PopupMenuButton<String>(
                                                                  tooltip: 'Changer le statut',
                                                                  onSelected: (val) => _updatePrescriptionQuickStatus(
                                                                    context,
                                                                    prescriptionId: prescriptionId,
                                                                    data: data,
                                                                    newStatus: val,
                                                                  ),
                                                                  itemBuilder: (ctx) => [
                                                                    if (!(data['status'] == 'out_for_delivery' && (data['delivery_id'] ?? '').toString().isNotEmpty))
                                                                    PopupMenuItem(
                                                                      value: 'delivered',
                                                                      child: Row(
                                                                        children: [
                                                                          const Icon(Icons.check_circle_rounded, color: Color(0xFF00A884), size: 18),
                                                                          const SizedBox(width: 8),
                                                                          Text('Marquer Livrée', style: GoogleFonts.outfit(fontSize: 13)),
                                                                        ],
                                                                      ),
                                                                    ),
                                                                    PopupMenuItem(
                                                                      value: 'non_recupere',
                                                                      child: Row(
                                                                        children: [
                                                                          const Icon(Icons.hourglass_empty_rounded, color: Color(0xFFE67E22), size: 18),
                                                                          const SizedBox(width: 8),
                                                                          Text('Marquer Non récupérée', style: GoogleFonts.outfit(fontSize: 13)),
                                                                        ],
                                                                      ),
                                                                    ),
                                                                    PopupMenuItem(
                                                                      value: 'cancelled',
                                                                      child: Row(
                                                                        children: [
                                                                          const Icon(Icons.cancel_rounded, color: Color(0xFFE53935), size: 18),
                                                                          const SizedBox(width: 8),
                                                                          Text('Annuler l\'ordonnance', style: GoogleFonts.outfit(fontSize: 13)),
                                                                        ],
                                                                      ),
                                                                    ),
                                                                  ],
                                                                  child: Container(
                                                                    height: 38,
                                                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                                                    decoration: BoxDecoration(
                                                                      color: const Color(0xFFF1F5F9),
                                                                      borderRadius: BorderRadius.circular(8),
                                                                      border: Border.all(color: const Color(0xFFCBD5E1)),
                                                                    ),
                                                                    child: const Icon(Icons.more_horiz_rounded, color: Color(0xFF334155), size: 20),
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ] else
                                                            Container(
                                                              width: double.infinity,
                                                              height: 36,
                                                              decoration: BoxDecoration(
                                                                color: (badge['color'] as Color).withOpacity(0.12),
                                                                borderRadius: BorderRadius.circular(8),
                                                              ),
                                                              alignment: Alignment.center,
                                                              child: Text(
                                                                status == 'cancelled' || status == 'canceled' || status == 'annulé' || status == 'annulée' || status == 'refused'
                                                                    ? AppI18n.instance.t('ph_rx_cancelled_done')
                                                                    : AppI18n.instance.t('ph_rx_delivered_done'),
                                                                style: GoogleFonts.outfit(color: badge['color'] as Color, fontWeight: FontWeight.bold, fontSize: 12),
                                                              ),
                                                            ),
                                                        ],
                                                      ),
                                                    ),
                                                  );
                                                }).toList(),
                                              ),
                                          ],
                                        );
                                      },
                                    ),
                                    SizedBox(height: 20.0)
                                  ].divide(SizedBox(height: 24.0)),
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              left: 10.0,
              right: 10.0,
              bottom: 10.0,
              child: wrapWithModel(
                model: _model.navBarPharmaModel,
                updateCallback: () => safeSetState(() {}),
                child: NavBarPharmaWidget(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  DateTime? _parseDate(Map<String, dynamic> d) {
    final raw = d['created_at'] ?? d['createdAt'] ?? d['signature_timestamp'] ?? d['updated_at'];
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String && raw.trim().isNotEmpty) return DateTime.tryParse(raw.trim());
    return null;
  }

  /// Retourne la date d'activité la plus récente (updated_at > created_at)
  /// pour le filtrage par période (livraison d'hier visible dans 'aujourd'hui' si updated_at = aujourd'hui)
  DateTime? _parseActivityDate(Map<String, dynamic> d) {
    DateTime? rawToDate(dynamic raw) {
      if (raw is Timestamp) return raw.toDate().toLocal();
      if (raw is DateTime) return raw.toLocal();
      if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw).toLocal();
      if (raw is String && raw.trim().isNotEmpty) return DateTime.tryParse(raw.trim())?.toLocal();
      return null;
    }
    final updatedAt = rawToDate(d['delivered_at'] ?? d['cancelled_at'] ?? d['updated_at'] ?? d['updatedAt']);
    final createdAt = rawToDate(d['created_at'] ?? d['createdAt'] ?? d['signature_timestamp']);
    if (updatedAt != null && createdAt != null) {
      return updatedAt.isAfter(createdAt) ? updatedAt : createdAt;
    }
    return updatedAt ?? createdAt;
  }

  bool _isInSelectedPeriod(DateTime? dt, DateTime now) {
    if (_selectedPeriod == 'tout') return true;
    if (dt == null) return false;
    if (_selectedPeriod == 'jour') {
      return dt.year == now.year && dt.month == now.month && dt.day == now.day;
    } else if (_selectedPeriod == 'semaine') {
      final startOfWeek = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: now.weekday - 1));
      final endOfWeek = startOfWeek.add(const Duration(days: 7));
      return !dt.isBefore(startOfWeek) && dt.isBefore(endOfWeek);
    } else if (_selectedPeriod == 'mois') {
      return dt.year == now.year && dt.month == now.month;
    } else {
      return dt.year == now.year;
    }
  }

  bool _matchesStatusTab(String status, String tab) {
    switch (tab) {
      case 'nouvelles':
        return status == 'sent_to_pharmacy' || status == 'active' || status == 'pending';
      case 'en_preparation':
        return status == 'in_preparation' || status == 'preparing' || status == 'out_for_delivery';
      case 'livrees':
        return status == 'delivered' || status == 'livré' || status == 'livrée' || status == 'completed';
      case 'non_recuperees':
        return status == 'ready' || status == 'non_recupere' || status == 'unclaimed' || status == 'not_collected';
      case 'annulees':
        return status == 'cancelled' || status == 'canceled' || status == 'annulé' || status == 'annulée' || status == 'refused';
      case 'toutes':
      default:
        return true;
    }
  }

  String _emptyTitleForTab(String tab) {
    switch (tab) {
      case 'nouvelles':
        return AppI18n.instance.t('ph_empty_new');
      case 'en_preparation':
        return AppI18n.instance.t('ph_empty_preparing');
      case 'livrees':
        return AppI18n.instance.t('ph_empty_delivered');
      case 'non_recuperees':
        return AppI18n.instance.t('ph_empty_unclaimed');
      case 'annulees':
        return AppI18n.instance.t('ph_empty_cancelled');
      default:
        return AppI18n.instance.t('ph_empty_all');
    }
  }

  Map<String, dynamic> _statusBadgeInfo(String status) {
    if (status == 'delivered' || status == 'livré' || status == 'livrée' || status == 'completed') {
      return {'label': AppI18n.instance.t('ph_badge_delivered'), 'color': const Color(0xFF00A884)};
    }
    if (status == 'cancelled' || status == 'canceled' || status == 'annulé' || status == 'annulée' || status == 'refused') {
      return {'label': AppI18n.instance.t('ph_badge_cancelled'), 'color': const Color(0xFFE53935)};
    }
    if (status == 'non_recupere' || status == 'unclaimed' || status == 'not_collected') {
      return {'label': AppI18n.instance.t('ph_badge_unclaimed'), 'color': const Color(0xFFE67E22)};
    }
    if (status == 'ready') {
      return {'label': AppI18n.instance.t('ph_badge_ready'), 'color': const Color(0xFFE67E22)};
    }
    if (status == 'out_for_delivery') {
      return {'label': AppI18n.instance.t('ph_badge_delivering'), 'color': const Color(0xFF007560)};
    }
    if (status == 'in_preparation' || status == 'preparing') {
      return {'label': AppI18n.instance.t('ph_badge_preparing'), 'color': const Color(0xFFD97706)};
    }
    return {'label': AppI18n.instance.t('ph_badge_new'), 'color': const Color(0xFF007560)};
  }

  Widget _buildPeriodFilterBar() {
    final items = [
      {'key': 'tout', 'label': AppI18n.instance.t('ph_period_all')},
      {'key': 'jour', 'label': AppI18n.instance.t('ph_period_today')},
      {'key': 'semaine', 'label': AppI18n.instance.t('ph_period_week')},
      {'key': 'mois', 'label': AppI18n.instance.t('ph_period_month')},
      {'key': 'annee', 'label': AppI18n.instance.t('ph_period_year')},
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: FlutterFlowTheme.of(context).secondaryBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FlutterFlowTheme.of(context).alternate),
      ),
      child: Row(
        children: items.map((item) {
          final key = item['key']!;
          final active = _selectedPeriod == key;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => safeSetState(() => _selectedPeriod = key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: active ? const Color(0xFF007560) : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Text(
                  item['label']!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 11.5,
                    fontWeight: active ? FontWeight.bold : FontWeight.w500,
                    color: active ? Colors.white : FlutterFlowTheme.of(context).secondaryText,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStatusChips(Map<String, int> counts) {
    final tabs = [
      {'key': 'nouvelles', 'label': AppI18n.instance.t('ph_tab_new')},
      {'key': 'en_preparation', 'label': AppI18n.instance.t('ph_tab_preparing')},
      {'key': 'livrees', 'label': AppI18n.instance.t('ph_tab_delivered')},
      {'key': 'non_recuperees', 'label': AppI18n.instance.t('ph_tab_unclaimed')},
      {'key': 'annulees', 'label': AppI18n.instance.t('ph_tab_cancelled')},
      {'key': 'toutes', 'label': AppI18n.instance.t('ph_tab_all')},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: tabs.map((t) {
          final key = t['key']!;
          final count = counts[key] ?? 0;
          final active = _selectedStatusTab == key;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: InkWell(
              onTap: () => safeSetState(() => _selectedStatusTab = key),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: active
                      ? const Color(0xFF0F8A7E)
                      : FlutterFlowTheme.of(context).secondaryBackground,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: active
                        ? const Color(0xFF0F8A7E)
                        : FlutterFlowTheme.of(context).alternate,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      t['label']!,
                      style: GoogleFonts.outfit(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: active
                            ? Colors.white
                            : FlutterFlowTheme.of(context).primaryText,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: active
                            ? Colors.white.withOpacity(0.22)
                            : const Color(0xFF0F8A7E).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$count',
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: active ? Colors.white : const Color(0xFF0F8A7E),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Future<void> _updatePrescriptionQuickStatus(
    BuildContext context, {
    required String prescriptionId,
    required Map<String, dynamic> data,
    required String newStatus,
  }) async {
    final patUid = (data['patient_uid'] as String?) ?? '';
    String msg = 'Le statut de votre ordonnance a été mis à jour.';
    if (newStatus == 'non_recupere') {
      msg = 'Votre ordonnance est en attente de récupération en pharmacie.';
    } else if (newStatus == 'cancelled') {
      msg = 'Votre ordonnance a été annulée par la pharmacie.';
    } else if (newStatus == 'delivered') {
      msg = 'Votre ordonnance a été délivrée avec succès.';
    }

    try {
      await PrescriptionService.updateOrderStatus(
        prescriptionId: prescriptionId,
        newStatus: newStatus,
        patientUid: patUid,
        messageForPatient: msg,
        pharmacyUid: currentUserUid.isNotEmpty ? currentUserUid : (data['pharmacy_uid'] as String?),
        pharmacyName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : (data['pharmacy_name'] as String?),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Statut de l\'ordonnance mis à jour'),
            backgroundColor: Color(0xFF0F8A7E),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Widget _deliveryStepPill(String label, bool active) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF007560) : Colors.white,
          borderRadius: BorderRadius.circular(6),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.outfit(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: active ? Colors.white : Colors.grey.shade500,
          ),
        ),
      ),
    );
  }

  void _showAvailableLivreursSheet(
    BuildContext context, {
    required String prescriptionId,
    required Map<String, dynamic> data,
  }) {
    showModalBottomSheet3D(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AvailableLivreursModal(
        prescriptionId: prescriptionId,
        prescriptionData: data,
      ),
    );
  }
}

class _AvailableLivreursModal extends StatefulWidget {
  const _AvailableLivreursModal({
    required this.prescriptionId,
    required this.prescriptionData,
  });

  final String prescriptionId;
  final Map<String, dynamic> prescriptionData;

  @override
  State<_AvailableLivreursModal> createState() => _AvailableLivreursModalState();
}

class _AvailableLivreursModalState extends State<_AvailableLivreursModal> {
  bool _sending = false;

  Future<void> _sendToLivreur({
    String? livreurId,
    String? livreurName,
    String? livreurPhone,
    String? livreurVehicle,
  }) async {
    setState(() => _sending = true);
    try {
      final data = widget.prescriptionData;
      final meds = (data['medications'] as List<dynamic>?) ?? [];
      final firstMedName = meds.isNotEmpty && meds[0] is Map
          ? (meds[0]['name'] as String? ?? 'Ordonnance')
          : 'Ordonnance médicale';
      final patUid = (data['patient_uid'] as String?) ?? '';
      final patName = (data['patient_name'] as String?) ?? 'Patient';
      final patPhone = (data['patient_phone'] as String?) ?? (data['delivery_phone'] as String?) ?? '';
      final address = (data['delivery_address'] as String?) ?? 'Adresse patient';
      final pharmacyName = currentUserDisplayName.isNotEmpty
          ? currentUserDisplayName
          : ((data['pharmacy_name'] as String?) ?? 'Pharmacie Partenaire');

      final price = num.tryParse('${data['total_price'] ?? ''}') ?? 0;
      if (price <= 0) {
        throw "Fixez d'abord le prix : ouvrez le traitement de l'ordonnance.";
      }
      if (await PrescriptionService.linkedToActiveOrder(data)) {
        throw 'Cette ordonnance accompagne une commande : gérez la livraison depuis « Commandes ».';
      }
      // Stock réservé avant que la course soit proposée aux livreurs.
      await PrescriptionService.updateOrderStatus(
        prescriptionId: widget.prescriptionId,
        newStatus: 'out_for_delivery',
        patientUid: patUid,
        deliveryPersonName: livreurName ?? 'Livreur disponible',
        deliveryPersonPhone: livreurPhone ?? '',
        pharmacyUid: currentUserUid,
        pharmacyName: pharmacyName,
        messageForPatient: livreurName != null
            ? 'Votre ordonnance a été confiée au livreur $livreurName ($livreurPhone).'
            : 'Votre ordonnance a été envoyée aux livreurs disponibles.',
      );

      final deliveryPayload = <String, dynamic>{
        'prescription_id': widget.prescriptionId,
        'patient_name': patName,
        'patient_phone': patPhone,
        'patient_uid': patUid,
        'medicine_name': meds.length > 1 ? '$firstMedName (+${meds.length - 1})' : firstMedName,
        'quantity': meds.isNotEmpty ? meds.length : 1,
        'total_price': data['total_price'] ?? 0,
        'pharmacy_id': currentUserUid,
        'pharmacy_name': pharmacyName,
        'delivery_address': address,
        'status': 'pending_pickup',
        'delivery_status': 'pending_pickup',
        'livreur_id': livreurId,
        'livreur_name': livreurName,
        'livreur_phone': livreurPhone,
        'livreur_vehicle': livreurVehicle,
        'created_at': FieldValue.serverTimestamp(),
        'assigned_at': FieldValue.serverTimestamp(),
      };

      String deliveryId = (data['delivery_id'] as String?) ?? '';
      if (deliveryId.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('deliveries')
            .doc(deliveryId)
            .set(deliveryPayload, SetOptions(merge: true));
      } else {
        final ref = await FirebaseFirestore.instance.collection('deliveries').add(deliveryPayload);
        deliveryId = ref.id;
      }
        await createDeliveryCode(deliveryId: deliveryId, patientUid: (deliveryPayload['patient_uid'] ?? '').toString(), pharmacyId: currentUserUid);

      await FirebaseFirestore.instance.collection('prescriptions').doc(widget.prescriptionId).update({
        'delivery_type': 'delivery',
        'delivery_id': deliveryId,
        if (livreurId != null) 'livreur_id': livreurId,
      });

      if (livreurId != null && livreurId.isNotEmpty) {
        await FirebaseFirestore.instance.collection('notifications').add({
      'sender_uid': currentUserUid, // contrôlé par les règles
          'recipient_uid': livreurId,
          'user_uid': livreurId,
          'title': 'Nouvelle ordonnance à livrer',
          'message': '$pharmacyName vous a assigné une livraison ($firstMedName).',
          'type': 'delivery_assigned',
          'reference_id': deliveryId,
          'created_at': FieldValue.serverTimestamp(),
          'is_read': false,
        });
      }

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            livreurName != null
                ? 'Ordonnance envoyée à $livreurName 🚚 !'
                : 'Ordonnance diffusée aux livreurs disponibles 🚚 !',
          ),
          backgroundColor: const Color(0xFF007560),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _sending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.72,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 12, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Livreurs disponibles',
                      style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Choisissez un livreur en ligne pour cette ordonnance',
                      style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ],
                ),
                IconButton3D(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance.collection('livreurs').where('is_online', isEqualTo: true).snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final allDocs = snap.data?.docs ?? [];
                final onlineDocs = allDocs.where((d) => d.data()['is_online'] == true).toList();
                final offlineDocs = allDocs.where((d) => d.data()['is_online'] != true).toList();
                final sorted = [...onlineDocs, ...offlineDocs];

                if (sorted.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Aucun livreur enregistré pour le moment.',
                        style: GoogleFonts.outfit(color: Colors.grey.shade600),
                      ),
                    ),
                  );
                }

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (onlineDocs.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ElevatedButton3D.icon(
                          onPressed: _sending ? null : () => _sendToLivreur(),
                          icon: const Icon(Icons.campaign_rounded, size: 18),
                          label: Text(
                            'Diffuser à tous les livreurs disponibles (${onlineDocs.length})',
                            style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF007560),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ...sorted.map((doc) {
                      final d = doc.data();
                      final isOnline = d['is_online'] == true;
                      final name = (d['name'] ?? 'Livreur').toString();
                      final phone = (d['phone'] ?? '').toString();
                      final vehicle = (d['vehicle'] ?? 'Moto').toString();
                      final city = (d['city'] ?? '').toString();

                      return Opacity(
                        opacity: isOnline ? 1.0 : 0.5,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isOnline ? const Color(0xFFF0FDF9) : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isOnline ? const Color(0xFF86EFAC) : Colors.grey.shade300,
                            ),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: isOnline ? const Color(0xFF007560) : Colors.grey.shade400,
                                child: const Icon(Icons.two_wheeler_rounded, color: Colors.white, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            name,
                                            style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: isOnline ? const Color(0xFF00A884) : Colors.grey,
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            isOnline ? 'En ligne' : 'Hors ligne',
                                            style: GoogleFonts.outfit(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      '$vehicle ${city.isNotEmpty ? "• $city" : ""} ${phone.isNotEmpty ? "• $phone" : ""}',
                                      style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade700),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton3D(
                                onPressed: (!isOnline || _sending)
                                    ? null
                                    : () => _sendToLivreur(
                                          livreurId: doc.id,
                                          livreurName: name,
                                          livreurPhone: phone,
                                          livreurVehicle: vehicle,
                                        ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF007560),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                ),
                                child: Text('Envoyer', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
