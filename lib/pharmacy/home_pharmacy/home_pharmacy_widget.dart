import 'dart:async';
import '/backend/pharmacy_balance.dart';
import '/components/log_out_widget.dart';
import '/backend/pharmacy_delivery_service.dart';
import '/components/verification_pending_banner.dart';
import '/flutter_flow/anim3d.dart';
import '/components/header_waves_background.dart';
import '/components/nav_bar_pharma_widget.dart';
import '/components/stateitem_widget.dart';
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/app_i18n.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'dart:ui';
import '/index.dart';
import '/auth/role_guard.dart';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'home_pharmacy_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/components/notification_bell_widget.dart';
export 'home_pharmacy_model.dart';

class HomePharmacyWidget extends StatefulWidget {
  const HomePharmacyWidget({super.key});

  static String routeName = 'HomePharmacy';
  static String routePath = '/homePharmacy';

  @override
  State<HomePharmacyWidget> createState() => _HomePharmacyWidgetState();
}

class _HomePharmacyWidgetState extends State<HomePharmacyWidget> {
  late HomePharmacyModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  String _selectedPeriod = 'semaine'; // 'jour', 'semaine', 'mois', 'annee'
  String _chartMetric = 'caisse'; // 'caisse', 'commandes', 'ordonnances'

  Stream<QuerySnapshot<Map<String, dynamic>>>? _ordersStream;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _transactionsStream;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _prescriptionsStream;
  Stream<List<Map<String, dynamic>>>? _productsStream;

  List<Map<String, dynamic>> _withdrawals = [];
  StreamSubscription<List<Map<String, dynamic>>>? _withdrawalSub;
  List<Map<String, dynamic>> _momoPayments = [];
  StreamSubscription<List<Map<String, dynamic>>>? _momoSub;

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => HomePharmacyModel());
    if (currentUserUid.isNotEmpty) {
      _withdrawalSub = pharmacyWithdrawals(currentUserUid).listen((w) {
        if (mounted) setState(() => _withdrawals = w);
      }, onError: (_) {});
      _momoSub = pharmacyMomoPayments(currentUserUid).listen((p) {
        if (mounted) setState(() => _momoPayments = p);
      }, onError: (_) {});
    }

    _model.switchValue = true;
    _model.textController ??= TextEditingController();
    _model.textFieldFocusNode ??= FocusNode();

    if (currentUserUid.isNotEmpty) {
      _ordersStream = FirebaseFirestore.instance
          .collection('orders')
          .where('pharmacy_id', isEqualTo: currentUserUid)
          .snapshots();
      _transactionsStream = FirebaseFirestore.instance
          .collection('transactions')
          .where('pharmacy_id', isEqualTo: currentUserUid)
          .snapshots();
      _prescriptionsStream = FirebaseFirestore.instance
          .collection('prescriptions')
          .where('pharmacy_uid', isEqualTo: currentUserUid)
          .snapshots();
      _productsStream = FirebaseFirestore.instance
          .collection('pharmacies')
          .doc(currentUserUid)
          .collection('products')
          .snapshots()
          .asyncMap((subSnap) async {
            final subList = subSnap.docs
                .map((d) => {...d.data(), '_docId': d.id})
                .toList();
            final medSnap = await FirebaseFirestore.instance
                .collection('medicines')
                .where('pharmacy_uid', isEqualTo: currentUserUid)
                .get();
            final medList = medSnap.docs
                .map((d) => {...d.data(), '_docId': d.id})
                .toList();
            final seen = <String>{};
            final merged = <Map<String, dynamic>>[];
            for (final item in [...subList, ...medList]) {
              final n = ((item['name'] as String?) ?? item['_docId'].toString())
                  .toLowerCase()
                  .trim();
              if (seen.add(n)) merged.add(item);
            }
            return merged;
          });
    }

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      safeSetState(() {});
      // Garde-fou : cet espace est reserve aux comptes pharmacies.
      await guardRole(context, 'pharmacie');
      // Codes de remise manquants (anciennes livraisons, ou création interrompue).
      ensureDeliveryCodes(currentUserUid);
      if (currentUserUid.isNotEmpty) {
        try {
          final pharmaRef = FirebaseFirestore.instance.collection('pharmacies').doc(currentUserUid);
          final pharmaSnap = await pharmaRef.get();
          if (!pharmaSnap.exists) {
            final userDoc = await FirebaseFirestore.instance.collection('users').doc(currentUserUid).get();
            final ud = userDoc.data() ?? {};
            final pName = (ud['name'] ?? ud['nom'] ?? currentUserDisplayName ?? 'Pharmacie').toString();
            final pPhone = (ud['phone'] ?? ud['telephone'] ?? '').toString();
            final pCity = (ud['city'] ?? ud['ville'] ?? 'Brazzaville').toString();
            await pharmaRef.set({
              'id': currentUserUid,
              'uid': currentUserUid,
              'name': pName.isNotEmpty ? pName : 'Pharmacie Partenaire',
              'pharmacy_name': pName.isNotEmpty ? pName : 'Pharmacie Partenaire',
              'phone': pPhone,
              'phone_number': pPhone,
              'city': pCity,
              'address': pCity,
              'email': currentUserEmail,
              'is_open': true,
              'is_available': true,
              'is_guard': false,
              'status': 'actif',
              'verification_status': (ud['verification_status'] ?? 'verified').toString() == 'verified' ? 'verified' : 'pending',
              'guard_hours': '08h00 - 20h00',
              'hours': '08h00 - 20h00',
              'created_at': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          }
        } catch (_) {}
      }
    });
  }

  @override
  void dispose() {
    _withdrawalSub?.cancel();
    _momoSub?.cancel();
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
        backgroundColor: Color(0xFFF8F9FA),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          flexibleSpace: const HeaderWavesBackground(),
          automaticallyImplyLeading: false,
          titleSpacing: 16.0,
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
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 44.0,
                        height: 44.0,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.12),
                              blurRadius: 6.0,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(4.0),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22.0),
                          child: Image.asset(
                            'assets/images/Logo_Mini-removebg-preview.png',
                            width: 36.0,
                            height: 36.0,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      Text(
                        'Allô Docteur',
                        style: FlutterFlowTheme.of(context).titleLarge.override(
                              font: GoogleFonts.outfit(
                                fontWeight: FontWeight.bold,
                                fontStyle: FlutterFlowTheme.of(context)
                                    .titleLarge
                                    .fontStyle,
                              ),
                              color: Colors.white,
                              fontSize: 18.0,
                              letterSpacing: 0.0,
                              fontWeight: FontWeight.bold,
                              fontStyle: FlutterFlowTheme.of(context)
                                  .titleLarge
                                  .fontStyle,
                              lineHeight: 1.4,
                            ),
                      ),
                    ].divide(SizedBox(width: 10.0)),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.max,
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      NotificationBellWidget(iconColor: FlutterFlowTheme.of(context).onPrimary, size: 24.0),
                      FlutterFlowIconButton(
                        borderRadius: 10.0,
                        buttonSize: 40.0,
                        fillColor: FlutterFlowTheme.of(context).surface15,
                        icon: Icon(
                          Icons.logout_rounded,
                          color: FlutterFlowTheme.of(context).onPrimary,
                          size: 24.0,
                        ),
                        onPressed: () async {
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
                                  child: LogOutWidget(),
                                ),
                              );
                            },
                          ).then((value) => safeSetState(() {}));
                        },
                      ),
                    ].divide(SizedBox(width: 8.0)),
                  ),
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
                    const VerificationPendingBanner(),
                    const BlockedDeliveriesBanner(),
                    StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                      stream: currentUserUid.isNotEmpty
                          ? FirebaseFirestore.instance.collection('users').doc(currentUserUid).snapshots()
                          : null,
                      builder: (context, userSnapshot) {
                        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                          stream: currentUserUid.isNotEmpty
                              ? FirebaseFirestore.instance.collection('practitioners').doc(currentUserUid).snapshots()
                              : null,
                          builder: (context, practSnapshot) {
                            final userData = userSnapshot.data?.data();
                            final practData = practSnapshot.data?.data();

                            final userStatus = ((userData?['status'] as String?) ?? '').toLowerCase().trim();
                            final practStatus = ((practData?['status'] as String?) ?? '').toLowerCase().trim();

                            // Seule la vérification par l'administrateur fait foi (comptes antérieurs : sans champ = vérifiés).
                            final vs = (userData?['verification_status'] ?? 'verified').toString();
                            final isValidated = vs == 'verified' && userStatus != 'rejeté' && practStatus != 'rejeté';

                            final rawName = (practData?['name'] as String?) ??
                                (userData?['displayName'] as String?) ??
                                (userData?['name'] as String?) ??
                                (currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Pharmacie Partenaire');
                            final displayName = rawName.trim().isNotEmpty ? rawName.trim() : 'Pharmacie Partenaire';

                            final photoUrl = (practData?['photo_url'] as String?) ??
                                (userData?['photoUrl'] as String?) ??
                                (userData?['photo_url'] as String?) ??
                                currentUserPhoto;

                        return Padding(
                          padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 4.0),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16.0),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFFFFFF), Color(0xFFF1FAF6)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(20.0),
                              border: Border.all(color: const Color(0xFFDCEEE6), width: 1.0),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF007560).withOpacity(0.06),
                                  blurRadius: 14,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 7.0,
                                            height: 7.0,
                                            decoration: const BoxDecoration(
                                              color: Color(0xFF00A884),
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 6.0),
                                          Flexible(
                                            child: Text(
                                              '${AppI18n.instance.t('ph_hello')}, $displayName',
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.outfit(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                                color: const Color(0xFF2D6A4F),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6.0),
                                      Text(
                                        AppI18n.instance.t('ph_hero_title'),
                                        style: GoogleFonts.outfit(
                                          color: const Color(0xFF0D3328),
                                          fontSize: 20.0,
                                          fontWeight: FontWeight.w900,
                                          height: 1.15,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                      const SizedBox(height: 5.0),
                                      Text(
                                        AppI18n.instance.t('ph_hero_subtitle'),
                                        style: GoogleFonts.outfit(
                                          color: const Color(0xFF4A6B5F),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                          height: 1.3,
                                        ),
                                      ),
                                      const SizedBox(height: 10.0),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
                                        decoration: BoxDecoration(
                                          color: (isValidated ? const Color(0xFF00A884) : const Color(0xFFE67E22))
                                              .withOpacity(0.12),
                                          borderRadius: BorderRadius.circular(20.0),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              isValidated ? Icons.verified_rounded : Icons.pending_outlined,
                                              color: isValidated ? const Color(0xFF00A884) : const Color(0xFFE67E22),
                                              size: 14.0,
                                            ),
                                            const SizedBox(width: 5.0),
                                            Flexible(
                                              child: Text(
                                                isValidated
                                                    ? AppI18n.instance.t('ph_partner_validated')
                                                    : AppI18n.instance.t('ph_pending_validation'),
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.outfit(
                                                  fontWeight: FontWeight.w600,
                                                  color: isValidated ? const Color(0xFF0E8A58) : const Color(0xFFE67E22),
                                                  fontSize: 11.5,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 14.0),
                                Container(
                                  width: 84.0,
                                  height: 84.0,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFF007560).withOpacity(0.2),
                                      width: 2.0,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.08),
                                        blurRadius: 8,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(3.0),
                                    child: ClipOval(
                                      child: photoUrl.isNotEmpty
                                          ? CachedNetworkImage(
                                              fadeInDuration: const Duration(milliseconds: 0),
                                              fadeOutDuration: const Duration(milliseconds: 0),
                                              imageUrl: photoUrl,
                                              width: 78.0,
                                              height: 78.0,
                                              fit: BoxFit.cover,
                                            )
                                          : Container(
                                              width: 78.0,
                                              height: 78.0,
                                              decoration: BoxDecoration(
                                                color: FlutterFlowTheme.of(context).primary,
                                                shape: BoxShape.circle,
                                              ),
                                              alignment: Alignment.center,
                                              child: Text(
                                                displayName.isNotEmpty ? displayName[0].toUpperCase() : 'P',
                                                style: GoogleFonts.outfit(
                                                  color: Colors.white,
                                                  fontSize: 32.0,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                          },
                        );
                      },
                    ),
                    // ─── TABLEAU DE BORD GLOBAL PHARMACIE ───
                    _buildPharmacyGlobalDashboard(),
                    Container(
                      width: double.infinity,
                      height: 100.0,
                      decoration: BoxDecoration(),
                    ),
                  ]
                      .divide(SizedBox(height: 20.0))
                      .addToEnd(SizedBox(height: 10.0)),
                ),
              ),
              Align(
                alignment: const AlignmentDirectional(0.0, 1.0),
                child: wrapWithModel(
                  model: _model.navBarPharmaModel,
                  updateCallback: () => safeSetState(() {}),
                  child: const NavBarPharmaWidget(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // GESTION GLOBALE & TABLEAU DE BORD PHARMACIE
  // ══════════════════════════════════════════════════════════════
  double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return double.tryParse(value.toString().replaceAll(',', '.').trim()) ?? 0.0;
  }

  /// Date d'activité la plus récente (max(updated_at, created_at))
  /// pour le filtrage par période (une ordonnance livrée aujourd'hui
  /// apparaît dans "aujourd'hui" même si créée hier)
  DateTime? _parsePharmaDate(Map<String, dynamic> d) {
    DateTime? rawToDate(dynamic raw) {
      if (raw is Timestamp) return raw.toDate().toLocal();
      if (raw is DateTime) return raw.toLocal();
      if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw).toLocal();
      if (raw is String && raw.trim().isNotEmpty) {
        return DateTime.tryParse(raw.trim())?.toLocal();
      }
      return null;
    }
    final updatedAt = rawToDate(
        d['delivered_at'] ?? d['cancelled_at'] ?? d['updated_at'] ?? d['updatedAt']);
    final createdAt = rawToDate(
        d['created_at'] ?? d['createdAt'] ?? d['signature_timestamp'] ?? d['timestamp']);
    // Fallback sur le champ 'date' (format dd/MM/yyyy)
    if (updatedAt == null && createdAt == null) {
      final dateStr = (d['date'] ?? '').toString().trim();
      if (dateStr.isNotEmpty) {
        final iso = DateTime.tryParse(dateStr)?.toLocal();
        if (iso != null) return iso;
        final parts = dateStr.split('/');
        if (parts.length == 3) {
          final day = int.tryParse(parts[0]);
          final month = int.tryParse(parts[1]);
          final year = int.tryParse(parts[2]);
          if (day != null && month != null && year != null) {
            return DateTime(year, month, day);
          }
        }
      }
      return null;
    }
    if (updatedAt != null && createdAt != null) {
      return updatedAt.isAfter(createdAt) ? updatedAt : createdAt;
    }
    return updatedAt ?? createdAt;
  }

  bool _isInSelectedPeriod(DateTime? dt, DateTime now) {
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

  String _formatFcfa(double value) {
    final intVal = value.round();
    final str = intVal.toString();
    final buf = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      final idxFromRight = str.length - i;
      if (i > 0 && idxFromRight % 3 == 0) buf.write(' ');
      buf.write(str[i]);
    }
    return '${buf.toString()} F';
  }

  Widget _buildPharmacyGlobalDashboard() {
    if (currentUserUid.isEmpty) return const SizedBox.shrink();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _transactionsStream,
      builder: (context, transSnap) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _ordersStream,
          builder: (context, ordersSnap) {
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _prescriptionsStream,
              builder: (context, presSnap) {
                return StreamBuilder<List<Map<String, dynamic>>>(
                  stream: _productsStream,
                  builder: (context, prodSnap) {
                    final now = DateTime.now();

                    // 1. Catalogue : disponibles, manquants (rupture), stock faible
                    final products = prodSnap.data ?? [];
                    int availableCount = 0;
                    int missingCount = 0;
                    int lowStockCount = 0;

                    for (final p in products) {
                      final stockNum = p['stock'] is num
                          ? (p['stock'] as num).toInt()
                          : (int.tryParse((p['stock'] ?? '').toString()) ??
                              (p['is_in_stock'] == false ? 0 : 10));
                      final availStr = (p['availability'] ?? '').toString().toLowerCase();
                      final isOut = stockNum <= 0 ||
                          p['is_in_stock'] == false ||
                          availStr.contains('rupture');
                      if (isOut) {
                        missingCount++;
                      } else {
                        availableCount++;
                        if (stockNum <= 5) {
                          lowStockCount++;
                        }
                      }
                    }

                    // 2. Ordonnances reçues (filtrées par pharmacie et période)
                    final allPres = (presSnap.data?.docs ?? []).where((doc) {
                      final d = doc.data();
                      final pUid = (d['pharmacy_uid'] ??
                              d['pharmacy_id'] ??
                              d['pharmacyId'] ??
                              '')
                          .toString();
                      return pUid == currentUserUid;
                    }).toList();

                    final periodPres = allPres.where((doc) {
                      return _isInSelectedPeriod(_parsePharmaDate(doc.data()), now);
                    }).toList();

                    int presPending = 0;
                    int presDelivered = 0;
                    for (final doc in periodPres) {
                      final st = ((doc.data()['status'] as String?) ?? '').toLowerCase().trim();
                      if (st == 'delivered' ||
                          st == 'livré' ||
                          st == 'livrer' ||
                          st == 'livrée' ||
                          st == 'completed') {
                        presDelivered++;
                      } else if (st != 'cancelled' && st != 'canceled' && st != 'annulé' && st != 'annulée' && st != 'refused') {
                        presPending++;
                      }
                    }

                    // 3. Caisse globale + Commandes livrées + Top produits vendus
                    double globalEncaisse = 0.0;
                    double periodRevenue = 0.0;
                    double periodCounterRevenue = 0.0;
                    double periodDeliveryRevenue = 0.0;
                    double periodWithdrawals = 0.0;

                    int periodOrdersTotal = 0;
                    int periodOrdersDelivered = 0;
                    int periodOrdersInProgress = 0;

                    final transDocs = transSnap.data?.docs ?? [];
                    // Une vente déjà écrite en caisse n'est pas recomptée depuis sa commande ou son ordonnance.
                    final cashed = cashedSources(transDocs.map((d) => d.data()));
                    for (final doc in transDocs) {
                      final d = doc.data();
                      final type = (d['type'] ?? '').toString().toLowerCase();
                      final amount = _toDouble(d['amount'] ?? d['total_price']);
                      final dt = _parsePharmaDate(d);
                      final inPeriod = _isInSelectedPeriod(dt, now);

                      if (type == 'retrait') {
                        // ancienne écriture « retrait » : jamais transmise à l'administrateur
                      } else {
                        globalEncaisse += amount;
                        if (inPeriod) {
                          periodRevenue += amount;
                          if (type == 'commande' || type == 'ordonnance') {
                            periodDeliveryRevenue += amount;
                          } else {
                            periodCounterRevenue += amount;
                          }
                        }
                      }
                    }

                    final orderDocs = ordersSnap.data?.docs ?? [];
                    for (final doc in orderDocs) {
                      final d = doc.data();
                      final orderType = (d['order_type'] ?? '').toString().toLowerCase();
                      if (orderType == 'comptoir') continue;

                      final status = (d['status'] ?? '').toString().toLowerCase().trim();
                      final amount = _toDouble(d['total_price'] ?? d['amount']);
                      final dt = _parsePharmaDate(d);
                      final inPeriod = _isInSelectedPeriod(dt, now);

                      final isDelivered = status == 'delivered' ||
                          status == 'livré' ||
                          status == 'livrée' ||
                          status == 'completed';

                      final counted = cashed.contains(doc.id);
                      if (isDelivered && !counted) {
                        globalEncaisse += amount;
                      }

                      if (inPeriod) {
                        periodOrdersTotal++;
                        if (isDelivered) {
                          periodOrdersDelivered++;
                          if (!counted) {
                            periodRevenue += amount;
                            periodDeliveryRevenue += amount;
                          }
                        } else if (status != 'cancelled' && status != 'refused') {
                          periodOrdersInProgress++;
                        }
                      }
                    }

                    // Inclure également les ordonnances (prescriptions) livrées / en cours dans les commandes
                    for (final doc in allPres) {
                      final d = doc.data();
                      final status = (d['status'] ?? '').toString().toLowerCase().trim();
                      final amount = _toDouble(d['total_price'] ?? d['amount']);
                      final dt = _parsePharmaDate(d);
                      final inPeriod = _isInSelectedPeriod(dt, now);

                      final isDelivered = status == 'delivered' ||
                          status == 'livré' ||
                          status == 'livrée' ||
                          status == 'completed';
                      final isInProgress = status == 'in_preparation' ||
                          status == 'preparing' ||
                          status == 'out_for_delivery' ||
                          status == 'ready';

                      final counted = cashed.contains(doc.id) || cashed.contains((d['order_id'] ?? '').toString());
                      if (isDelivered && !counted) {
                        globalEncaisse += amount;
                      }

                      if (inPeriod) {
                        periodOrdersTotal++;
                        if (isDelivered) {
                          periodOrdersDelivered++;
                          if (!counted) {
                            periodRevenue += amount;
                            periodDeliveryRevenue += amount;
                          }
                        } else if (isInProgress) {
                          periodOrdersInProgress++;
                        }
                      }
                    }

                    // Demandes de retrait de la période et solde retirable (Mobile Money).
                    for (final w in _withdrawals) {
                      if (w['status'] != 'rejected' && _isInSelectedPeriod(_parsePharmaDate(w), now)) {
                        periodWithdrawals += _toDouble(w['amount']);
                      }
                    }
                    final globalBalance =
                        pharmacyAvailable(_momoPayments, deliveredOrderIds(orderDocs), _withdrawals);

                    // 4. Construction des points de courbe selon la période et métrique
                    int bucketCount = 7;
                    List<String> xLabels = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
                    if (_selectedPeriod == 'jour') {
                      bucketCount = 6;
                      xLabels = ['00h', '04h', '08h', '12h', '16h', '20h'];
                    } else if (_selectedPeriod == 'mois') {
                      bucketCount = 4;
                      xLabels = ['S1', 'S2', 'S3', 'S4'];
                    } else if (_selectedPeriod == 'annee') {
                      bucketCount = 12;
                      xLabels = ['J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];
                    }

                    final List<double> chartBuckets = List.filled(bucketCount, 0.0);

                    int? bucketIndexForDate(DateTime? dt) {
                      if (dt == null || !_isInSelectedPeriod(dt, now)) return null;
                      if (_selectedPeriod == 'jour') {
                        return (dt.hour ~/ 4).clamp(0, 5);
                      } else if (_selectedPeriod == 'semaine') {
                        return (dt.weekday - 1).clamp(0, 6);
                      } else if (_selectedPeriod == 'mois') {
                        return ((dt.day - 1) ~/ 7).clamp(0, 3);
                      } else {
                        return (dt.month - 1).clamp(0, 11);
                      }
                    }

                    if (_chartMetric == 'caisse') {
                      for (final doc in transDocs) {
                        final d = doc.data();
                        if ((d['type'] ?? '').toString().toLowerCase() == 'retrait') continue;
                        final idx = bucketIndexForDate(_parsePharmaDate(d));
                        if (idx != null) {
                          chartBuckets[idx] += _toDouble(d['amount'] ?? d['total_price']);
                        }
                      }
                      for (final doc in orderDocs) {
                        final d = doc.data();
                        if ((d['order_type'] ?? '').toString().toLowerCase() == 'comptoir') continue;
                        if (cashed.contains(doc.id)) continue;
                        final st = (d['status'] ?? '').toString().toLowerCase().trim();
                        if (st != 'delivered' && st != 'livré' && st != 'livrée' && st != 'completed') continue;
                        final idx = bucketIndexForDate(_parsePharmaDate(d));
                        if (idx != null) {
                          chartBuckets[idx] += _toDouble(d['total_price'] ?? d['amount']);
                        }
                      }
                      for (final doc in allPres) {
                        final d = doc.data();
                        if (cashed.contains(doc.id) || cashed.contains((d['order_id'] ?? '').toString())) continue;
                        final st = (d['status'] ?? '').toString().toLowerCase().trim();
                        if (st != 'delivered' && st != 'livré' && st != 'livrée' && st != 'completed') continue;
                        final idx = bucketIndexForDate(_parsePharmaDate(d));
                        if (idx != null) {
                          chartBuckets[idx] += _toDouble(d['total_price'] ?? d['amount']);
                        }
                      }
                    } else if (_chartMetric == 'commandes') {
                      for (final doc in orderDocs) {
                        final d = doc.data();
                        final st = (d['status'] ?? '').toString().toLowerCase().trim();
                        if (st != 'delivered' && st != 'livré' && st != 'livrée' && st != 'completed') continue;
                        final idx = bucketIndexForDate(_parsePharmaDate(d));
                        if (idx != null) {
                          chartBuckets[idx] += 1.0;
                        }
                      }
                      for (final doc in allPres) {
                        final d = doc.data();
                        final st = (d['status'] ?? '').toString().toLowerCase().trim();
                        if (st != 'delivered' && st != 'livré' && st != 'livrée' && st != 'completed') continue;
                        final idx = bucketIndexForDate(_parsePharmaDate(d));
                        if (idx != null) {
                          chartBuckets[idx] += 1.0;
                        }
                      }
                    } else {
                      for (final doc in periodPres) {
                        final idx = bucketIndexForDate(_parsePharmaDate(doc.data()));
                        if (idx != null) {
                          chartBuckets[idx] += 1.0;
                        }
                      }
                    }

                    final maxBucketVal = chartBuckets.fold<double>(0.0, (m, v) => math.max(m, v));
                    final maxY = maxBucketVal <= 0
                        ? (_chartMetric == 'caisse' ? 10000.0 : 5.0)
                        : (maxBucketVal * 1.25);

                    final periodTitle = _selectedPeriod == 'jour'
                        ? AppI18n.instance.t('ph_period_today')
                        : _selectedPeriod == 'semaine'
                            ? AppI18n.instance.t('ph_period_week')
                            : _selectedPeriod == 'mois'
                                ? AppI18n.instance.t('ph_period_month')
                                : AppI18n.instance.t('ph_period_year');

                    final deliveryRate = periodOrdersTotal > 0
                        ? ((periodOrdersDelivered / periodOrdersTotal) * 100).round()
                        : 0;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── EN-TÊTE + SÉLECTEUR DE PÉRIODE ──
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF007560).withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(Icons.analytics_rounded,
                                        color: Color(0xFF007560), size: 18),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    AppI18n.instance.t('ph_global_mgmt'),
                                    style: GoogleFonts.outfit(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: FlutterFlowTheme.of(context).primaryText,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                periodTitle,
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF007560),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: FlutterFlowTheme.of(context).secondaryBackground,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: FlutterFlowTheme.of(context).alternate),
                            ),
                            child: Row(
                              children: [
                                _buildPeriodChip('jour', AppI18n.instance.t('ph_period_day')),
                                _buildPeriodChip('semaine', AppI18n.instance.t('ph_period_week')),
                                _buildPeriodChip('mois', AppI18n.instance.t('ph_period_month')),
                                _buildPeriodChip('annee', AppI18n.instance.t('ph_period_year')),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // ── CARTE CAISSE GLOBALE & TRÉSORERIE ──
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF007560), Color(0xFF0F8A7E)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF007560).withOpacity(0.26),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.point_of_sale_rounded,
                                            color: Colors.white, size: 18),
                                        const SizedBox(width: 6),
                                        Text(
                                          '${AppI18n.instance.t('ph_wallet_prefix')} ($periodTitle)',
                                          style: GoogleFonts.outfit(
                                            color: Colors.white.withOpacity(0.9),
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                    InkWell(
                                      onTap: () => context.pushNamed(PharmaWalletWidget.routeName),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.18),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              AppI18n.instance.t('ph_manage_wallet'),
                                              style: GoogleFonts.outfit(
                                                color: Colors.white,
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(width: 2),
                                            const Icon(Icons.chevron_right_rounded,
                                                color: Colors.white, size: 15),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '${_formatFcfa(periodRevenue)} CFA',
                                      style: GoogleFonts.outfit(
                                        color: Colors.white,
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          AppI18n.instance.t('ph_global_balance'),
                                          style: GoogleFonts.outfit(
                                            color: Colors.white70,
                                            fontSize: 10.5,
                                          ),
                                        ),
                                        Text(
                                          '${_formatFcfa(globalBalance)} CFA',
                                          style: GoogleFonts.outfit(
                                            color: Colors.white,
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    _buildWalletMiniBadge(
                                        AppI18n.instance.t('ph_counter'), _formatFcfa(periodCounterRevenue)),
                                    const SizedBox(width: 8),
                                    _buildWalletMiniBadge(
                                        AppI18n.instance.t('ph_delivered'), _formatFcfa(periodDeliveryRevenue)),
                                    const SizedBox(width: 8),
                                    _buildWalletMiniBadge(
                                        AppI18n.instance.t('ph_withdrawals'), _formatFcfa(periodWithdrawals)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // ── GRILLE KPI (4 CARTES : LIVRÉES, ORDONNANCES, DISPONIBLES, MANQUANTS) ──
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  _buildPharmaKpiCard(
                                    title: AppI18n.instance.t('ph_kpi_delivered_orders'),
                                    value: '$periodOrdersDelivered',
                                    subtitle:
                                        '$deliveryRate${AppI18n.instance.t('ph_kpi_delivered_rate')} ($periodOrdersInProgress ${AppI18n.instance.t('ph_kpi_in_progress')})',
                                    icon: Icons.local_shipping_rounded,
                                    color: const Color(0xFF007560),
                                  ),
                                  const SizedBox(width: 10),
                                  _buildPharmaKpiCard(
                                    title: AppI18n.instance.t('ph_kpi_rx_received'),
                                    value: '${periodPres.length}',
                                    subtitle:
                                        '$presDelivered ${AppI18n.instance.t('ph_kpi_processed')} • $presPending ${AppI18n.instance.t('ph_kpi_pending')}',
                                    icon: Icons.receipt_long_rounded,
                                    color: const Color(0xFF007560),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  _buildPharmaKpiCard(
                                    title: AppI18n.instance.t('ph_kpi_avail_products'),
                                    value: '$availableCount',
                                    subtitle: '${AppI18n.instance.t('ph_kpi_out_of')} ${products.length} ${AppI18n.instance.t('ph_kpi_products_in_stock')}',
                                    icon: Icons.inventory_2_rounded,
                                    color: const Color(0xFF00A884),
                                  ),
                                  const SizedBox(width: 10),
                                  _buildPharmaKpiCard(
                                    title: AppI18n.instance.t('ph_kpi_missing_products'),
                                    value: '$missingCount',
                                    subtitle:
                                        '$lowStockCount ${AppI18n.instance.t('ph_kpi_low_stock')}',
                                    icon: Icons.warning_amber_rounded,
                                    color: missingCount > 0
                                        ? const Color(0xFFE53935)
                                        : const Color(0xFFE67E22),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // ── COURBE D'ÉVOLUTION (CAISSE / COMMANDES LIVRÉES / ORDONNANCES) ──
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: FlutterFlowTheme.of(context).secondaryBackground,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: FlutterFlowTheme.of(context).alternate),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.03),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      AppI18n.instance.t('ph_chart_evolution'),
                                      style: GoogleFonts.outfit(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: FlutterFlowTheme.of(context).primaryText,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.all(3),
                                      decoration: BoxDecoration(
                                        color: FlutterFlowTheme.of(context).primaryBackground,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Row(
                                        children: [
                                          _buildMetricToggle('caisse', AppI18n.instance.t('ph_wallet_prefix')),
                                          _buildMetricToggle('commandes', AppI18n.instance.t('ph_delivered')),
                                          _buildMetricToggle('ordonnances', AppI18n.instance.t('ph_nav_rx')),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                SizedBox(
                                  height: 185,
                                  child: LineChart(
                                    LineChartData(
                                      minY: 0,
                                      maxY: maxY,
                                      gridData: FlGridData(
                                        show: true,
                                        drawVerticalLine: false,
                                        horizontalInterval: maxY / 4,
                                        getDrawingHorizontalLine: (val) => FlLine(
                                          color: Colors.grey.withOpacity(0.15),
                                          strokeWidth: 1,
                                        ),
                                      ),
                                      borderData: FlBorderData(show: false),
                                      titlesData: FlTitlesData(
                                        topTitles: const AxisTitles(
                                            sideTitles: SideTitles(showTitles: false)),
                                        rightTitles: const AxisTitles(
                                            sideTitles: SideTitles(showTitles: false)),
                                        leftTitles: AxisTitles(
                                          sideTitles: SideTitles(
                                            showTitles: true,
                                            reservedSize: 42,
                                            interval: maxY / 4,
                                            getTitlesWidget: (val, meta) {
                                              if (val == 0) {
                                                return Text('0',
                                                    style: GoogleFonts.outfit(
                                                        fontSize: 10,
                                                        color: Colors.grey));
                                              }
                                              final label = _chartMetric == 'caisse' && val >= 1000
                                                  ? '${(val / 1000).toStringAsFixed(0)}k'
                                                  : val.round().toString();
                                              return Text(label,
                                                  style: GoogleFonts.outfit(
                                                      fontSize: 10,
                                                      color: Colors.grey[600]));
                                            },
                                          ),
                                        ),
                                        bottomTitles: AxisTitles(
                                          sideTitles: SideTitles(
                                            showTitles: true,
                                            interval: 1,
                                            getTitlesWidget: (val, meta) {
                                              final idx = val.toInt();
                                              if (idx < 0 || idx >= xLabels.length) {
                                                return const SizedBox.shrink();
                                              }
                                              return Padding(
                                                padding: const EdgeInsets.only(top: 6),
                                                child: Text(
                                                  xLabels[idx],
                                                  style: GoogleFonts.outfit(
                                                    fontSize: 10.5,
                                                    color: Colors.grey[700],
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                      lineBarsData: [
                                        LineChartBarData(
                                          spots: List.generate(
                                            chartBuckets.length,
                                            (i) => FlSpot(i.toDouble(), chartBuckets[i]),
                                          ),
                                          isCurved: true,
                                          preventCurveOverShooting: true,
                                          color: _chartMetric == 'caisse'
                                              ? const Color(0xFF007560)
                                              : _chartMetric == 'commandes'
                                                  ? const Color(0xFF00A884)
                                                  : const Color(0xFF007560),
                                          barWidth: 3,
                                          dotData: const FlDotData(show: true),
                                          belowBarData: BarAreaData(
                                            show: true,
                                            gradient: LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                (_chartMetric == 'caisse'
                                                        ? const Color(0xFF007560)
                                                        : _chartMetric == 'commandes'
                                                            ? const Color(0xFF00A884)
                                                            : const Color(0xFF007560))
                                                    .withOpacity(0.24),
                                                Colors.transparent,
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      ],
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildPeriodChip(String key, String label) {
    final active = _selectedPeriod == key;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => safeSetState(() => _selectedPeriod = key),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF007560) : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.outfit(
              fontSize: 12.5,
              fontWeight: active ? FontWeight.bold : FontWeight.w500,
              color: active ? Colors.white : FlutterFlowTheme.of(context).secondaryText,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetricToggle(String key, String label) {
    final active = _chartMetric == key;
    return GestureDetector(
      onTap: () => safeSetState(() => _chartMetric = key),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF007560) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 11,
            fontWeight: active ? FontWeight.bold : FontWeight.w500,
            color: active ? Colors.white : FlutterFlowTheme.of(context).secondaryText,
          ),
        ),
      ),
    );
  }

  Widget _buildWalletMiniBadge(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.14),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: Colors.white70,
                fontSize: 10,
              ),
            ),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPharmaKpiCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return card3DExpanded(Expanded(
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: FlutterFlowTheme.of(context).secondaryBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: FlutterFlowTheme.of(context).alternate),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      color: FlutterFlowTheme.of(context).secondaryText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: FlutterFlowTheme.of(context).primaryText,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 10,
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ));
  }
}


/// Livraisons bloquées après 5 codes de remise incorrects : la pharmacie vérifie, puis débloque.
class BlockedDeliveriesBanner extends StatelessWidget {
  const BlockedDeliveriesBanner({super.key});

  @override
  Widget build(BuildContext context) {
    if (currentUserUid.isEmpty) return const SizedBox.shrink();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('deliveries')
          .where('pharmacy_id', isEqualTo: currentUserUid)
          .where('code_attempts', isGreaterThanOrEqualTo: kMaxCodeAttempts)
          .snapshots(),
      builder: (context, snap) {
        final docs = (snap.data?.docs ?? []).where((d) => d.data()['status'] == 'in_progress').toList();
        if (docs.isEmpty) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFDECEC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.red.shade200),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('🔒 Livraisons bloquées (5 codes incorrects)',
                style: GoogleFonts.outfit(fontWeight: FontWeight.w700, color: Colors.red.shade800)),
            const SizedBox(height: 4),
            Text('Appelez le patient et le livreur avant de débloquer.',
                style: GoogleFonts.outfit(fontSize: 12, color: const Color(0xFF0D2B1F))),
            ...docs.map((d) => Row(children: [
                  Expanded(
                    child: Text('${d.data()['medicine_name'] ?? 'Commande'} — ${d.data()['patient_name'] ?? ''}',
                        style: GoogleFonts.outfit(fontSize: 13)),
                  ),
                  TextButton(onPressed: () => unlockDeliveryCode(d.id), child: const Text('Débloquer')),
                ])),
          ]),
        );
      },
    );
  }
}
