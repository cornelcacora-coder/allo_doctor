import 'dart:async';
import '/backend/pharmacy_balance.dart';
import '/backend/prescription_service.dart';
import '/components/document_download_helper.dart';
import '/components/courier_cash_card.dart';
import '/backend/pharmacy_stock_service.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/components/header_waves_background.dart';
import '/auth/role_guard.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/components/nav_bar_pharma_widget.dart';
import '/flutter_flow/app_i18n.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'pharma_wallet_model.dart';

export 'pharma_wallet_model.dart';

/// Caisse & Trésorerie Pharmacie 100% Dynamique
class PharmaWalletWidget extends StatefulWidget {
  const PharmaWalletWidget({super.key});

  static String routeName = 'pharmaWallet';
  static String routePath = '/pharmaWallet';

  /// Ouvre le modal d'encaissement en caisse, éventuellement pré-rempli depuis une ordonnance ou commande.
  static Future<bool?> showDirectSaleModal(
    BuildContext context, {
    String? initialProductName,
    String? initialPrice,
    int initialQuantity = 1,
    String? initialClientName,
    String? initialPaymentMethod,
    String? prescriptionId,
    String? orderId,
  }) async {
    final uid = currentUserUid;
    final nameController = TextEditingController(text: initialProductName ?? '');
    final clientController = TextEditingController(text: initialClientName ?? '');
    final priceController = TextEditingController(text: initialPrice ?? '');
    int quantity = initialQuantity > 0 ? initialQuantity : 1;
    const momo = 'Mobile Money (MoMo)';
    // Reprend le choix du patient ; la pharmacie corrige selon ce qu'elle a réellement reçu.
    String paymentMethod = isMobileMoneySale({'payment_method': initialPaymentMethod}) ? momo : 'Espèces';
    bool isSaving = false;

    int parseIntVal(dynamic v) {
      if (v == null) return 0;
      if (v is int) return v;
      if (v is double) return v.toInt();
      return int.tryParse(v.toString()) ?? 0;
    }

    return showModalBottomSheet3D<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final unitPrice = double.tryParse(priceController.text.trim()) ?? 0.0;
          final totalPrice = unitPrice * quantity;

          return Container(
            padding: EdgeInsets.only(
              top: 20,
              left: 20,
              right: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            decoration: BoxDecoration(
              color: FlutterFlowTheme.of(ctx).secondaryBackground,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F8A7E).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.point_of_sale_rounded, color: Color(0xFF0F8A7E), size: 24),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppI18n.instance.t('ph_cashier_modal_title'),
                                style: GoogleFonts.outfit(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: FlutterFlowTheme.of(ctx).primaryText,
                                ),
                              ),
                              Text(
                                AppI18n.instance.t('ph_cashier_modal_sub'),
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  color: FlutterFlowTheme.of(ctx).secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      IconButton3D(
                        icon: Icon(Icons.close, color: FlutterFlowTheme.of(ctx).secondaryText),
                        onPressed: () => Navigator.pop(modalCtx, false),
                      ),
                    ],
                  ),
                  const Divider(height: 24),

                  InkWell(
                    onTap: () {
                      Navigator.pop(modalCtx, false);
                      context.pushNamed(BarcodeScannerWidget.routeName);
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F8A7E).withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF0F8A7E).withOpacity(0.3)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.qr_code_scanner_rounded, color: Color(0xFF0F8A7E), size: 20),
                          const SizedBox(width: 8),
                          Text(
                            AppI18n.instance.t('ph_scan_barcode'),
                            style: GoogleFonts.outfit(
                              color: const Color(0xFF0F8A7E),
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  Field3D(child: TextField(
                    controller: nameController,
                    onChanged: (_) => setModalState(() {}),
                    decoration: InputDecoration(
                      labelText: AppI18n.instance.t('ph_med_name_req'),
                      hintText: AppI18n.instance.t('ph_med_name_hint'),
                      prefixIcon: const Icon(Icons.medication_rounded, color: Color(0xFF0F8A7E)),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  )),
                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Field3D(child: TextField(
                          controller: priceController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: AppI18n.instance.t('ph_unit_price_req'),
                            hintText: AppI18n.instance.t('ph_unit_price_hint'),
                            prefixIcon: const Icon(Icons.payments_outlined, color: Color(0xFF0F8A7E)),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                          onChanged: (_) => setModalState(() {}),
                        )),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          decoration: BoxDecoration(
                            border: Border.all(color: FlutterFlowTheme.of(ctx).alternate),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              InkWell(
                                onTap: () {
                                  if (quantity > 1) {
                                    setModalState(() => quantity--);
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: FlutterFlowTheme.of(ctx).primaryBackground,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.remove, size: 16),
                                ),
                              ),
                              Text(
                                '$quantity',
                                style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              InkWell(
                                onTap: () {
                                  setModalState(() => quantity++);
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF0F8A7E),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.add, size: 16, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  Field3D(child: TextField(
                    controller: clientController,
                    decoration: InputDecoration(
                      labelText: AppI18n.instance.t('ph_client_name_opt'),
                      hintText: AppI18n.instance.t('ph_client_name_hint'),
                      prefixIcon: const Icon(Icons.person_outline_rounded, color: Colors.grey),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  )),
                  const SizedBox(height: 14),

                  Text('Payé en :', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final m in const ['Espèces', momo]) ...[
                        Expanded(
                          child: ChoiceChip(
                            label: Text(m == momo ? 'Mobile Money' : m,
                                style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold)),
                            selected: paymentMethod == m,
                            onSelected: (val) {
                              if (val) setModalState(() => paymentMethod = m);
                            },
                          ),
                        ),
                        if (m != momo) const SizedBox(width: 10),
                      ],
                    ],
                  ),
                  const SizedBox(height: 18),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F8A7E).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppI18n.instance.t('ph_total_to_collect'),
                          style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                        Text(
                          '${totalPrice.toStringAsFixed(0)} F CFA',
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: const Color(0xFF0F8A7E),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton3D.icon(
                      icon: isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Icon(Icons.check_circle_rounded, color: Colors.white),
                      label: Text(
                        isSaving
                            ? AppI18n.instance.t('ph_saving')
                            : '${AppI18n.instance.t('ph_validate_collection')} (${totalPrice.toStringAsFixed(0)} F)',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F8A7E),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: (isSaving || nameController.text.trim().isEmpty || unitPrice <= 0)
                          ? null
                          : () async {
                              setModalState(() => isSaving = true);
                              try {
                                final now = DateTime.now();
                                final salePayload = {
                                  'type': prescriptionId != null
                                      ? 'ordonnance'
                                      : (orderId != null ? 'commande' : 'vente_directe'),
                                  'status': 'completed',
                                  'product_name': nameController.text.trim(),
                                  'title': 'Vente comptoir - ${nameController.text.trim()}',
                                  'quantity': quantity,
                                  'unit_price': unitPrice,
                                  'amount': totalPrice,
                                  'total_price': totalPrice,
                                  'payment_method': paymentMethod,
                                  'client_name': clientController.text.trim().isNotEmpty ? clientController.text.trim() : 'Client comptoir',
                                  'pharmacy_id': uid,
                                  'pharmacy_uid': uid,
                                  if (prescriptionId != null) 'prescription_id': prescriptionId,
                                  if (orderId != null) 'order_id': orderId,
                                  'createdAt': FieldValue.serverTimestamp(),
                                  'created_at': FieldValue.serverTimestamp(),
                                  'date': '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}',
                                };

                                bool orderAlreadyReserved = false;
                                final isRx = prescriptionId != null && prescriptionId.isNotEmpty;
                                void stop(String msg) {
                                  setModalState(() => isSaving = false);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(msg), backgroundColor: Colors.red));
                                }
                                if (isRx) {
                                  final rx = (await FirebaseFirestore.instance.collection('prescriptions').doc(prescriptionId).get()).data() ?? {};
                                  if (rx['status'] == 'delivered') {
                                    stop('Cette ordonnance a déjà été délivrée.');
                                    return;
                                  }
                                  if (await PrescriptionService.linkedToActiveOrder(rx)) {
                                    stop('Cette ordonnance accompagne une commande : encaissez-la depuis « Commandes ».');
                                    return;
                                  }
                                  // Stock retiré médicament par médicament, vente unique « rx_ ».
                                  await PrescriptionService.updateOrderStatus(
                                    prescriptionId: prescriptionId,
                                    newStatus: 'delivered',
                                    patientUid: (rx['patient_uid'] ?? '').toString(),
                                    pharmacyUid: uid,
                                    paymentMethod: paymentMethod,
                                    totalPrice: totalPrice,
                                    messageForPatient: 'Votre ordonnance a été retirée en pharmacie.',
                                  );
                                } else if (orderId != null && orderId.isNotEmpty) {
                                  // Une commande ne s'encaisse qu'une fois, et seulement si elle est confirmée.
                                  final oSnap = await FirebaseFirestore.instance.collection('orders').doc(orderId).get();
                                  final oStatus = (oSnap.data()?['status'] ?? '').toString();
                                  final txRef = FirebaseFirestore.instance.collection('transactions').doc('order_$orderId');
                                  if ((oSnap.data()?['delivery_id'] ?? '').toString().isNotEmpty) {
                                    stop('Course en cours : la remise se valide avec le code du patient.');
                                    return;
                                  }
                                  if (oStatus != 'confirmed' || (await txRef.get()).exists) {
                                    setModalState(() => isSaving = false);
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                                      content: Text("Cette commande a déjà été encaissée ou n'est pas confirmée."),
                                      backgroundColor: Colors.red,
                                    ));
                                    return;
                                  }
                                  orderAlreadyReserved = oSnap.data()?['stock_reserved'] == true;
                                  await txRef.set(salePayload);
                                } else {
                                  await FirebaseFirestore.instance.collection('transactions').add(salePayload);
                                }
                                if (!isRx && orderId != null && orderId.isNotEmpty) {
                                  await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
                                    'status': 'delivered',
                                    'delivery_status': 'delivered',
                                    'updated_at': FieldValue.serverTimestamp(),
                                  });
                                } else if (!isRx) {
                                  await FirebaseFirestore.instance.collection('orders').add({
                                    ...salePayload,
                                    'order_type': 'comptoir',
                                    'delivery_mode': 'retrait_pharmacie',
                                  });
                                }

                                final prodName = nameController.text.trim();
                                // Stock : déjà retiré à la confirmation pour une commande ; sinon on le retire ici.
                                if (!isRx && prodName.isNotEmpty && !orderAlreadyReserved) {
                                  final ok = await PharmacyStockService.adjust(uid, name: prodName, delta: -quantity);
                                  if (!ok && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                      content: Text('Attention : « $prodName » introuvable ou stock insuffisant — stock non mis à jour.'),
                                      backgroundColor: Colors.orange.shade800,
                                    ));
                                  }
                                }

                                if (ctx.mounted) Navigator.pop(modalCtx, true);
                                if (context.mounted) {
                                  final phName = currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Pharmacie Allô Docteur';
                                  final clName = clientController.text.trim().isNotEmpty ? clientController.text.trim() : 'Client comptoir';
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Vente de ${totalPrice.toStringAsFixed(0)} F CFA encaissée avec succès !'),
                                      backgroundColor: const Color(0xFF00A884),
                                      action: SnackBarAction(
                                        label: 'REÇU',
                                        textColor: Colors.white,
                                        onPressed: () {
                                          DocumentDownloadHelper.downloadOrderReceipt(
                                            context,
                                            orderId: orderId ?? prescriptionId ?? 'VENTE-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
                                            productName: prodName.isNotEmpty ? prodName : 'Médicament',
                                            pharmacyName: phName,
                                            totalPrice: totalPrice.toStringAsFixed(0),
                                            quantity: quantity,
                                            deliveryMode: 'Comptoir Officine',
                                            paymentMode: paymentMethod,
                                            clientName: clName,
                                          );
                                        },
                                      ),
                                    ),
                                  );
                                }
                              } catch (e) {
                                setModalState(() => isSaving = false);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red),
                                  );
                                }
                              }
                            },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  State<PharmaWalletWidget> createState() => _PharmaWalletWidgetState();
}

class _PharmaWalletWidgetState extends State<PharmaWalletWidget> {
  late PharmaWalletModel _model;
  final scaffoldKey = GlobalKey<ScaffoldState>();

  String _filterType = 'all'; // 'all', 'vente_directe', 'commande', 'ordonnance', 'retrait'
  String? _pharmacyId;

  List<Map<String, dynamic>> _withdrawals = [];
  StreamSubscription<List<Map<String, dynamic>>>? _withdrawalSub;
  List<Map<String, dynamic>> _momoPayments = [];
  StreamSubscription<List<Map<String, dynamic>>>? _momoSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await guardRole(context, 'pharmacie');
    });
    _model = createModel(context, () => PharmaWalletModel());
    _loadPharmacyId();
    if (currentUserUid.isNotEmpty) {
      _withdrawalSub = pharmacyWithdrawals(currentUserUid).listen((w) {
        if (mounted) setState(() => _withdrawals = w);
      }, onError: (_) {});
      _momoSub = pharmacyMomoPayments(currentUserUid).listen((p) {
        if (mounted) setState(() => _momoPayments = p);
      }, onError: (_) {});
    }
  }

  Future<void> _loadPharmacyId() async {
    final uid = currentUserUid;
    if (uid.isEmpty) return;
    try {
      final pharmaDoc = await FirebaseFirestore.instance.collection('pharmacies').doc(uid).get();
      if (pharmaDoc.exists) {
        if (mounted) setState(() => _pharmacyId = uid);
        return;
      }
      final query = await FirebaseFirestore.instance
          .collection('pharmacies')
          .where('owner_uid', isEqualTo: uid)
          .limit(1)
          .get();
      if (query.docs.isNotEmpty && mounted) {
        setState(() => _pharmacyId = query.docs.first.id);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _withdrawalSub?.cancel();
    _momoSub?.cancel();
    _model.dispose();
    super.dispose();
  }

  double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }

  int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }

  // ══════════════════════════════════════════════════════════════
  // MODAL : NOUVELLE VENTE DIRECTE (COMPTOIR / CAISSE)
  // ══════════════════════════════════════════════════════════════
  Future<void> _showDirectSaleModal(BuildContext context) async {
    await PharmaWalletWidget.showDirectSaleModal(context);
    if (mounted) safeSetState(() {});
  }

  // ══════════════════════════════════════════════════════════════
  // MODAL : EFFECTUER UN RETRAIT
  // ══════════════════════════════════════════════════════════════
  Future<void> _showWithdrawalModal(BuildContext context, double currentBalance) async {
    final uid = currentUserUid;
    final amountController = TextEditingController();
    final phoneController = TextEditingController();
    String operator = 'MTN Mobile Money'; // 'MTN Mobile Money', 'Airtel Money'
    bool isSaving = false;

    await showModalBottomSheet3D(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final amount = double.tryParse(amountController.text.trim()) ?? 0.0;
          final isOver = amount > currentBalance;

          return Container(
            padding: EdgeInsets.only(
              top: 20,
              left: 20,
              right: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            decoration: BoxDecoration(
              color: FlutterFlowTheme.of(ctx).secondaryBackground,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F8A7E).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF0F8A7E), size: 24),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Demander un retrait',
                                style: GoogleFonts.outfit(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: FlutterFlowTheme.of(ctx).primaryText,
                                ),
                              ),
                              Text(
                                'Vers votre compte Mobile Money',
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  color: FlutterFlowTheme.of(ctx).secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      IconButton3D(
                        icon: Icon(Icons.close, color: FlutterFlowTheme.of(ctx).secondaryText),
                        onPressed: () => Navigator.pop(modalCtx),
                      ),
                    ],
                  ),
                  const Divider(height: 24),

                  // Solde disponible actuel
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F8A7E).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Solde disponible :', style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600)),
                        Text('${currentBalance.toStringAsFixed(0)} F CFA',
                            style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.bold, color: const Color(0xFF0F8A7E))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Opérateur
                  Text('Opérateur Mobile Money :', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          avatar: const Icon(Icons.phone_android, size: 16, color: Color(0xFFE67E22)),
                          label: Text('MTN MoMo', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold)),
                          selected: operator == 'MTN Mobile Money',
                          selectedColor: const Color(0xFFFFF3CD),
                          onSelected: (val) {
                            if (val) setModalState(() => operator = 'MTN Mobile Money');
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ChoiceChip(
                          avatar: const Icon(Icons.phone_iphone, size: 16, color: Colors.red),
                          label: Text('Airtel Money', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold)),
                          selected: operator == 'Airtel Money',
                          selectedColor: const Color(0xFFFFE5E5),
                          onSelected: (val) {
                            if (val) setModalState(() => operator = 'Airtel Money');
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Montant
                  Field3D(child: TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Montant à retirer (F CFA)',
                      prefixIcon: const Icon(Icons.payments_rounded, color: Color(0xFF0F8A7E)),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      errorText: isOver ? 'Le montant dépasse votre solde disponible' : null,
                    ),
                    onChanged: (_) => setModalState(() {}),
                  )),
                  const SizedBox(height: 14),

                  // Numéro
                  Field3D(child: TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Numéro de réception (ex: 06 123 45 67)',
                      prefixIcon: const Icon(Icons.phone, color: Color(0xFF0F8A7E)),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  )),
                  const SizedBox(height: 20),

                  // Bouton Valider Retrait
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton3D.icon(
                      icon: isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Icon(Icons.check, color: Colors.white),
                      label: Text(
                        isSaving ? 'Envoi...' : 'Confirmer la demande de retrait',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F8A7E),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: (isSaving || amount <= 0 || isOver || phoneController.text.trim().isEmpty)
                          ? null
                          : () async {
                              setModalState(() => isSaving = true);
                              try {
                                final sent = await requestPharmacyWithdrawal(
                                    pharmacyId: uid, amount: amount, operator: operator, phone: phoneController.text.trim());
                                if (!sent) {
                                  setModalState(() => isSaving = false);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                                        content: Text('Une demande de retrait est déjà en cours de traitement.')));
                                  }
                                  return;
                                }

                                if (ctx.mounted) Navigator.pop(modalCtx);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Demande de retrait de ${amount.toStringAsFixed(0)} F CFA transmise à l\'administrateur.'),
                                      backgroundColor: const Color(0xFF00A884),
                                    ),
                                  );
                                }
                                safeSetState(() {});
                              } catch (e) {
                                setModalState(() => isSaving = false);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red),
                                  );
                                }
                              }
                            },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = currentUserUid;

    return ListenableBuilder(
      listenable: AppI18n.instance,
      builder: (context, _) => Scaffold(
      key: scaffoldKey,
      backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
          flexibleSpace: const HeaderWavesBackground(),
        automaticallyImplyLeading: false,
        elevation: 2.0,
        leading: IconButton3D(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          tooltip: 'Retour accueil pharmacie',
          onPressed: () => context.pushNamed(HomePharmacyWidget.routeName),
        ),
        title: Text3D(child: Text(
          AppI18n.instance.t('ph_wallet_title'),
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            color: Colors.white,
            fontSize: 18.0,
          ),
        )),
        actions: [
          IconButton3D(
            icon: const Icon(Icons.qr_code_scanner_rounded, color: Colors.white),
            tooltip: 'Scanner code-barres',
            onPressed: () => context.pushNamed(BarcodeScannerWidget.routeName),
          ),
          IconButton3D(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            tooltip: 'Actualiser',
            onPressed: () => safeSetState(() {}),
          ),
        ],
      ),
      body: uid.isEmpty
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF007560)))
          : Builder(
              builder: (context) {
                final pharmacyIds = <String>{
                  uid,
                  if (_pharmacyId != null && _pharmacyId!.isNotEmpty) _pharmacyId!,
                }.toList();
                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('transactions')
                      .where('pharmacy_id', whereIn: pharmacyIds)
                      .snapshots(),
                  builder: (ctxTrans, transSnap) {
                    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance
                          .collection('orders')
                          .where('pharmacy_id', whereIn: pharmacyIds)
                          .snapshots(),
                      builder: (ctxOrders, ordersSnap) {
                        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                          stream: FirebaseFirestore.instance
                              .collection('prescriptions')
                              .where('pharmacy_uid', whereIn: pharmacyIds)
                              .snapshots(),
                          builder: (ctxPres, presSnap) {
                        // 1. Calculs dynamiques de caisse
                        double totalEncaisse = 0.0;
                        double totalRetraits = 0.0;
                        double recetteAujourdhui = 0.0;
                        int commandesEnCours = 0;
                        int produitsVendus = 0;

                        final now = DateTime.now();
                        final todayStr = '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';

                        // Parsing des transactions manuelles / comptoir
                        final transDocs = transSnap.data?.docs ?? [];
                        for (final doc in transDocs) {
                          final d = doc.data();
                          final type = (d['type'] as String?) ?? '';
                          final amount = _toDouble(d['amount'] ?? d['total_price']);
                          final dDate = (d['date'] as String?) ?? '';

                          if (type == 'retrait') {
                            totalRetraits += amount;
                          } else {
                            totalEncaisse += amount;
                            if (dDate == todayStr) {
                              recetteAujourdhui += amount;
                            }
                            produitsVendus += _toInt(d['quantity'] ?? 1);
                          }
                        }

                        // Parsing des commandes en ligne
                        final orderDocs = ordersSnap.data?.docs ?? [];
                        for (final doc in orderDocs) {
                          final d = doc.data();
                          final status = (d['status'] as String?) ?? '';
                          final amount = _toDouble(d['total_price']);
                          final qty = _toInt(d['quantity'] ?? 1);
                          final orderType = (d['order_type'] as String?) ?? '';

                          // Éviter le double compte si déjà inséré en vente comptoir
                          if (orderType == 'comptoir') continue;

                          if (status == 'pending' || status == 'confirmed' || status == 'in_preparation') {
                            commandesEnCours++;
                          }
                          if (status == 'delivered') {
                            totalEncaisse += amount;
                            produitsVendus += qty;
                            final createdAt = d['created_at'] ?? d['createdAt'];
                            if (createdAt is Timestamp) {
                              final dt = createdAt.toDate();
                              if (dt.day == now.day && dt.month == now.month && dt.year == now.year) {
                                recetteAujourdhui += amount;
                              }
                            }
                          }
                        }

                        // Solde retirable : paiements MoMo reçus pour des commandes remises, moins les retraits.
                        final delivered = deliveredOrderIds(orderDocs);
                        final currentBalance = pharmacyAvailable(_momoPayments, delivered, _withdrawals);
                        final onHold = momoOnHold(_momoPayments, delivered);
                        // Paiements de test (MTN bac à sable et simulations) : affichés, jamais retirables.
                        var testTotal = onHold.test;
                        for (final o in orderDocs) {
                          if (o.data()['momo_simulated'] == true && o.data()['status'] != 'cancelled') {
                            testTotal += _toDouble(o.data()['total_price']);
                          }
                        }
                        final presCount = presSnap.data?.docs.length ?? 0;

                        // Liste unifiée des transactions
                        final List<Map<String, dynamic>> combinedList = [];
                        final Set<String> seenOrderIds = {};
                        for (final doc in transDocs) {
                          final d = Map<String, dynamic>.from(doc.data());
                          d['doc_id'] = doc.id;
                          final oid = d['order_id'] as String?;
                          if (oid != null && oid.isNotEmpty) {
                            seenOrderIds.add(oid);
                            // Enrichir le titre avec le statut réel de la commande si disponible
                            final matchedOrder = orderDocs.where((o) => o.id == oid).firstOrNull;
                            if (matchedOrder != null) {
                              final st = (matchedOrder.data()['status'] as String?) ?? '';
                              String statusLabel = '';
                              if (st == 'pending') statusLabel = ' • En attente';
                              else if (st == 'confirmed') statusLabel = ' • Confirmée';
                              else if (st == 'in_preparation') statusLabel = ' • En préparation';
                              else if (st == 'out_for_delivery') statusLabel = ' • En livraison';
                              else if (st == 'delivered') statusLabel = ' • Livrée';
                              else if (st == 'completed') statusLabel = ' • Terminée';
                              else if (st == 'cancelled') statusLabel = ' • Annulée';
                              final prod = (d['product_name'] as String?) ?? '';
                              d['title'] = (prod.isNotEmpty ? prod : 'Commande #${oid.substring(0, oid.length > 5 ? 5 : oid.length).toUpperCase()}') + statusLabel;
                            }
                          }
                          combinedList.add(d);
                        }
                        for (final doc in orderDocs) {
                          if (seenOrderIds.contains(doc.id)) continue;
                          final d = Map<String, dynamic>.from(doc.data());
                          final orderStatus = (d['status'] as String?) ?? '';
                          final orderType = (d['order_type'] as String?) ?? '';
                          // Inclure toutes les commandes en ligne (pas comptoir) dans l'historique
                          if (orderType != 'comptoir') {
                            d['doc_id'] = doc.id;
                            d['type'] = 'commande';
                            // Libellé statut lisible
                            String statusLabel = '';
                            if (orderStatus == 'pending') statusLabel = ' • En attente';
                            else if (orderStatus == 'confirmed') statusLabel = ' • Confirmée';
                            else if (orderStatus == 'in_preparation') statusLabel = ' • En préparation';
                            else if (orderStatus == 'out_for_delivery') statusLabel = ' • En livraison';
                            else if (orderStatus == 'delivered') statusLabel = ' • Livrée';
                            else if (orderStatus == 'completed') statusLabel = ' • Terminée';
                            else if (orderStatus == 'cancelled') statusLabel = ' • Annulée';
                            d['title'] = 'Commande #${doc.id.substring(0, doc.id.length > 5 ? 5 : doc.id.length).toUpperCase()}$statusLabel';
                            d['amount'] = _toDouble(d['total_price']);
                            combinedList.add(d);
                          }
                        }
                        // Inclure les ordonnances livrées
                        for (final doc in presSnap.data?.docs ?? []) {
                          final d = Map<String, dynamic>.from(doc.data());
                          final status = (d['status'] as String?) ?? '';
                          final isDelivered = status == 'delivered' ||
                              status == 'livré' ||
                              status == 'livrée' ||
                              status == 'completed';
                          if (!isDelivered) continue;
                          d['doc_id'] = doc.id;
                          d['type'] = 'ordonnance';
                          d['title'] = 'Ordonnance #${doc.id.substring(0, doc.id.length > 5 ? 5 : doc.id.length).toUpperCase()}';
                          d['amount'] = _toDouble(d['total_price'] ?? d['amount']);
                          combinedList.add(d);
                        }

                        // Demandes de retrait et leur suivi
                        for (final w in _withdrawals) {
                          final s = w['status'] == 'paid' ? 'versé' : (w['status'] == 'rejected' ? 'refusé' : 'en attente');
                          combinedList.add({...w, 'type': 'retrait', 'title': 'Retrait ${w['operator'] ?? ''} • $s'});
                        }

                        final hasPendingWithdrawal = _withdrawals.any((w) => w['status'] == 'pending');
                        final myWithdrawals = combinedList.where((i) => i['type'] == 'retrait').toList()
                          ..sort((a, b) {
                            final tA = a['created_at'];
                            final tB = b['created_at'];
                            return tA is Timestamp && tB is Timestamp ? tB.compareTo(tA) : 0;
                          });

                        // Filtrer
                        final filteredList = combinedList.where((item) {
                          if (_filterType == 'all') return true;
                          return item['type'] == _filterType;
                        }).toList();

                        // Trier par timestamp descendant
                        filteredList.sort((a, b) {
                          final tA = a['createdAt'] ?? a['created_at'];
                          final tB = b['createdAt'] ?? b['created_at'];
                          if (tA is Timestamp && tB is Timestamp) return tB.compareTo(tA);
                          return 0;
                        });

                        return Stack(
                          children: [
                            SingleChildScrollView(
                              padding: const EdgeInsets.only(bottom: 90),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const CourierCashCard(),
                                  const SizedBox(height: 12),
                                  // ─── CARTE SOLDE EN TEMPS RÉEL ───────────────────────
                                  Container(
                                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [Color(0xFF007560), Color(0xFF0F8A7E)],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      borderRadius: BorderRadius.only(
                                        bottomLeft: Radius.circular(24),
                                        bottomRight: Radius.circular(24),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          AppI18n.instance.t('ph_total_avail_balance'),
                                          style: GoogleFonts.outfit(
                                            color: Colors.white70,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: 1.0,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          '${currentBalance.toStringAsFixed(0)} F CFA',
                                          style: GoogleFonts.outfit(
                                            color: Colors.white,
                                            fontSize: 32,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        // 2 BOUTONS D'ACTION CLÉS
                                        Row(
                                          children: [
                                            Expanded(
                                              child: ElevatedButton3D.icon(
                                                icon: const Icon(Icons.add_shopping_cart_rounded, color: Color(0xFF007560), size: 18),
                                                label: Text(
                                                  AppI18n.instance.t('ph_collect_sale'),
                                                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFF007560)),
                                                ),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: Colors.white,
                                                  elevation: 0,
                                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                                ),
                                                onPressed: () => _showDirectSaleModal(context),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: ElevatedButton3D.icon(
                                                icon: const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF007560), size: 18),
                                                label: Text(
                                                  'Retirer',
                                                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFF007560)),
                                                ),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: Colors.white,
                                                  disabledBackgroundColor: Colors.white60,
                                                  elevation: 0,
                                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                                ),
                                                onPressed: (currentBalance <= 0 || hasPendingWithdrawal)
                                                    ? null
                                                    : () => _showWithdrawalModal(context, currentBalance),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          hasPendingWithdrawal
                                              ? 'Une demande de retrait attend la réponse de l\'administrateur.'
                                              : "Retirable : les paiements MoMo faits dans l'application, après remise de la commande.",
                                          style: GoogleFonts.outfit(color: Colors.white70, fontSize: 11),
                                        ),
                                        if (onHold.waiting > 0)
                                          Text('En attente de remise : ${onHold.waiting.toStringAsFixed(0)} F CFA',
                                              style: GoogleFonts.outfit(color: Colors.white, fontSize: 12)),
                                        if (testTotal > 0)
                                          Text('Paiements de TEST (argent fictif) : ${testTotal.toStringAsFixed(0)} F CFA',
                                              style: GoogleFonts.outfit(color: Colors.white, fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                  if (myWithdrawals.isNotEmpty) ...[
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                                      child: Text('Mes demandes de retrait',
                                          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15)),
                                    ),
                                    for (final w in myWithdrawals)
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                                        child: _buildTransactionRow(w, context),
                                      ),
                                  ],
                                ],
                              ),
                            ),

                            // Barre de navigation du bas
                            Align(
                              alignment: Alignment.bottomCenter,
                              child: Padding(
                                padding: const EdgeInsets.all(10.0),
                                child: wrapWithModel(
                                  model: _model.navBarPharmaModel,
                                  updateCallback: () => safeSetState(() {}),
                                  child: const NavBarPharmaWidget(),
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
            ),
      ),
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: FlutterFlowTheme.of(context).secondaryBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: FlutterFlowTheme.of(context).alternate),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: GoogleFonts.outfit(fontSize: 11, color: FlutterFlowTheme.of(context).secondaryText),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  value,
                  style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold, color: FlutterFlowTheme.of(context).primaryText),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String type, String label) {
    final isSel = _filterType == type;
    return ChoiceChip(
      label: Text(
        label,
        style: GoogleFonts.outfit(
          fontSize: 12,
          fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
          color: isSel ? Colors.white : FlutterFlowTheme.of(context).primaryText,
        ),
      ),
      selected: isSel,
      selectedColor: const Color(0xFF007560),
      backgroundColor: FlutterFlowTheme.of(context).secondaryBackground,
      onSelected: (val) {
        if (val) setState(() => _filterType = type);
      },
    );
  }

  Widget _buildTransactionRow(Map<String, dynamic> item, BuildContext context) {
    final type = (item['type'] as String?) ?? '';
    final isWithdrawal = type == 'retrait';
    final amount = _toDouble(item['amount'] ?? item['total_price']);
    final title = (item['title'] as String?) ?? (item['product_name'] as String?) ?? 'Transaction';
    final paymentMethod = (item['payment_method'] as String?) ?? (item['operator'] as String?) ?? 'Espèces';

    IconData icon;
    Color iconColor;
    if (isWithdrawal) {
      icon = Icons.arrow_outward_rounded;
      iconColor = const Color(0xFF0F8A7E);
    } else if (type == 'commande') {
      icon = Icons.local_shipping_rounded;
      iconColor = const Color(0xFF007560);
    } else if (type == 'ordonnance') {
      icon = Icons.receipt_long_rounded;
      iconColor = const Color(0xFF0F8A7E);
    } else {
      icon = Icons.point_of_sale_rounded;
      iconColor = const Color(0xFF00A884);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: FlutterFlowTheme.of(context).secondaryBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FlutterFlowTheme.of(context).alternate),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: FlutterFlowTheme.of(context).primaryBackground,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        paymentMethod,
                        style: GoogleFonts.outfit(fontSize: 10, color: FlutterFlowTheme.of(context).secondaryText, fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (item['client_name'] != null && item['client_name'].toString().isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Text(
                        '· ${item['client_name']}',
                        style: GoogleFonts.outfit(fontSize: 11, color: FlutterFlowTheme.of(context).secondaryText),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Text(
            isWithdrawal ? '- ${amount.toStringAsFixed(0)} F' : '+ ${amount.toStringAsFixed(0)} F',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: isWithdrawal ? const Color(0xFFE67E22) : const Color(0xFF00A884),
            ),
          ),
          if (!isWithdrawal) ...[
            const SizedBox(width: 8),
            IconButton3D(
              icon: const Icon(Icons.print_outlined, size: 20, color: Color(0xFF007560)),
              tooltip: 'Imprimer le reçu',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: () {
                DocumentDownloadHelper.downloadOrderReceipt(
                  context,
                  orderId: item['doc_id']?.toString() ?? 'TICKET',
                  productName: title,
                  pharmacyName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Pharmacie',
                  totalPrice: amount.toStringAsFixed(0),
                  quantity: _toInt(item['quantity'] ?? 1),
                  deliveryMode: item['delivery_mode']?.toString() ?? 'Comptoir Pharmacie',
                  paymentMode: paymentMethod,
                  clientName: item['client_name']?.toString() ?? 'Client',
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
