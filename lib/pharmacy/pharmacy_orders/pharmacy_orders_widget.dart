import '/patient/prescription_view_modal.dart';
import '/pharmacy/assign_delivery/assign_delivery_widget.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/backend/pharmacy_stock_service.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/components/header_waves_background.dart';
import '/auth/role_guard.dart';
import '/pharmacy/pharma_wallet/pharma_wallet_widget.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/order_expiration_service.dart';

// ---------------------------------------------------------------------------
//  PHARMACY ORDERS MANAGEMENT WIDGET
//  Route: /pharmacyOrders
//  Access: pharmacien uniquement
// ---------------------------------------------------------------------------

class PharmacyOrdersWidget extends StatefulWidget {
  const PharmacyOrdersWidget({super.key});

  static const String routeName = 'PharmacyOrders';
  static const String routePath = '/pharmacyOrders';

  @override
  State<PharmacyOrdersWidget> createState() => _PharmacyOrdersWidgetState();
}

class _PharmacyOrdersWidgetState extends State<PharmacyOrdersWidget>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<String> _pharmacyIds = [];
  bool _loadingPharmacy = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await guardRole(context, 'pharmacie');
    });
    _tabController = TabController(length: 3, vsync: this);
    _loadPharmacyId();
  }

  Future<void> _loadPharmacyId() async {
    final uid = currentUserUid;
    final ids = <String>{};
    if (uid.isNotEmpty) ids.add(uid);
    try {
      final pharmaDoc = await FirebaseFirestore.instance.collection('pharmacies').doc(uid).get();
      if (pharmaDoc.exists) ids.add(pharmaDoc.id);
      final qOwner = await FirebaseFirestore.instance.collection('pharmacies').where('owner_uid', isEqualTo: uid).get();
      for (final d in qOwner.docs) { ids.add(d.id); }
      final qUid = await FirebaseFirestore.instance.collection('pharmacies').where('uid', isEqualTo: uid).get();
      for (final d in qUid.docs) { ids.add(d.id); }
    } catch (_) {}
    if (ids.isNotEmpty) {
      OrderExpirationService.checkAndCancelExpiredOrders(pharmacyId: ids.first);
    }
    if (mounted) {
      setState(() {
        _pharmacyIds = ids.take(10).toList();
        _loadingPharmacy = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
          flexibleSpace: const HeaderWavesBackground(),
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            FlutterFlowIconButton(
              borderRadius: 10,
              buttonSize: 38,
              fillColor: Colors.white.withOpacity(0.15),
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(width: 12),
            Text('Gestion des Commandes',
                style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17)),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 12),
          unselectedLabelStyle: GoogleFonts.outfit(fontSize: 12),
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(text: 'En attente', icon: Icon(Icons.hourglass_empty, size: 16)),
            Tab(text: 'Confirmees', icon: Icon(Icons.check_circle_outline, size: 16)),
            Tab(text: 'Terminees', icon: Icon(Icons.done_all, size: 16)),
          ],
        ),
        elevation: 0,
      ),
      body: _loadingPharmacy
          ? const Center(child: CircularProgressIndicator())
          : _pharmacyIds.isEmpty
              ? _noPharmacyFound(context)
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _OrdersList(pharmacyIds: _pharmacyIds, status: 'pending'),
                    _OrdersList(pharmacyIds: _pharmacyIds, status: 'confirmed'),
                    _OrdersList(pharmacyIds: _pharmacyIds, status: 'delivered'),
                  ],
                ),
    );
  }

  Widget _noPharmacyFound(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.store_outlined, size: 60, color: FlutterFlowTheme.of(context).secondaryText),
          const SizedBox(height: 12),
          Text('Pharmacie introuvable',
              style: GoogleFonts.outfit(fontSize: 16, color: FlutterFlowTheme.of(context).secondaryText)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Orders List
// ─────────────────────────────────────────────────────────────────────────────
class _OrdersList extends StatelessWidget {
  const _OrdersList({required this.pharmacyIds, required this.status});
  final List<String> pharmacyIds;
  final String status;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('pharmacy_id', whereIn: pharmacyIds)
          .snapshots(),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('Erreur : ${snap.error}', style: GoogleFonts.outfit(color: Colors.red))));
        }
        final filtered = (snap.data?.docs ?? []).where((d) {
          final data = d.data() as Map<String, dynamic>;
          final st = (data['status'] as String? ?? 'pending').toLowerCase().trim(); if (status == 'confirmed') { return st == 'confirmed' || st == 'in_preparation' || st == 'ready' || st == 'out_for_delivery' || st == 'non_recupere'; } return st == status;
        }).toList()..sort((a, b) {
          final ta = (a.data() as Map<String, dynamic>)['created_at'] as Timestamp?;
          final tb = (b.data() as Map<String, dynamic>)['created_at'] as Timestamp?;
          if (ta == null && tb == null) return 0;
          if (ta == null) return 1;
          if (tb == null) return -1;
          return tb.compareTo(ta);
        });
        if (filtered.isEmpty) {
          return _EmptyState(status: status);
        }
        return ListView3D.builder(
          padding: const EdgeInsets.all(16),
          itemCount: filtered.length,
          itemBuilder: (_, i) {
            final doc = filtered[i];
            final data = doc.data() as Map<String, dynamic>;
            return _OrderCard(docId: doc.id, data: data, status: data['status'] == 'non_recupere' ? 'non_recupere' : status);
          },
        );
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final messages = {
      'pending': ('Aucune commande en attente', Icons.hourglass_empty),
      'confirmed': ('Aucune commande confirmee', Icons.check_circle_outline),
      'delivered': ('Aucune commande terminee', Icons.done_all),
    };
    final (msg, icon) = messages[status] ?? ('Aucune commande', Icons.inbox);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: theme.secondaryText.withOpacity(0.4)),
          const SizedBox(height: 12),
          Text(msg, style: GoogleFonts.outfit(color: theme.secondaryText, fontSize: 15)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Order Card
// ─────────────────────────────────────────────────────────────────────────────
class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.docId, required this.data, required this.status});
  final String docId;
  final Map<String, dynamic> data;
  final String status;

  String get _shortId => docId.length > 8 ? docId.substring(0, 8).toUpperCase() : docId.toUpperCase();

  String get _deliveryLabel => data['delivery_mode'] == 'delivery' ? 'Livraison' : 'Retrait';
  /// Mode de paiement choisi par le patient, repris tel quel à l'encaissement.
  String get _paymentLabel {
    switch (data['payment_mode']) {
      case 'momo':
        return 'Mobile Money (MoMo)';
      case 'delivery_cash':
        return 'Au livreur';
      default:
        return 'Chez le caissier';
    }
  }

  Color get _paymentColor => data['payment_mode'] == 'momo' ? const Color(0xFFFFAB00) : const Color(0xFF007560);
  IconData get _paymentIcon => switch (data['payment_mode']) {
        'momo' => Icons.phone_android,
        'delivery_cash' => Icons.delivery_dining,
        _ => Icons.store_mall_directory,
      };

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final ts = data['created_at'] as Timestamp?;
    final dateStr = ts != null
        ? '${ts.toDate().day.toString().padLeft(2, '0')}/${ts.toDate().month.toString().padLeft(2, '0')}/${ts.toDate().year}  ${ts.toDate().hour.toString().padLeft(2, '0')}:${ts.toDate().minute.toString().padLeft(2, '0')}'
        : '...';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: theme.primary.withOpacity(0.06),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.receipt_long_outlined, color: theme.primary, size: 16),
                    const SizedBox(width: 6),
                    Text('#$_shortId',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: theme.primary, fontSize: 14)),
                  ],
                ),
                Text(dateStr, style: GoogleFonts.outfit(color: theme.secondaryText, fontSize: 11)),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Patient info
                Row(
                  children: [
                    Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: theme.primary.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.person_outline, color: theme.primary, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(data['patient_name'] ?? 'Patient',
                              style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: theme.primaryText, fontSize: 14)),
                          if ((data['patient_phone'] as String? ?? '').isNotEmpty)
                            Text(data['patient_phone'],
                                style: GoogleFonts.outfit(color: theme.secondaryText, fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Medicine info
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F9FA),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          color: theme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.medication_rounded, color: theme.primary, size: 22),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(data['medicine_name'] ?? '',
                                style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: theme.primaryText)),
                            Text('Qte : ${data['quantity'] ?? 1}  •  ${data['unit_price'] ?? ''} FCFA/u',
                                style: GoogleFonts.outfit(color: theme.secondaryText, fontSize: 12)),
                          ],
                        ),
                      ),
                      Text('${data['total_price'] ?? ''} FCFA',
                          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: theme.primary, fontSize: 14)),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Mode chips
                Row(
                  children: [
                    _Chip(
                      icon: data['delivery_mode'] == 'delivery' ? Icons.delivery_dining : Icons.storefront,
                      label: _deliveryLabel,
                      color: const Color(0xFF007560),
                    ),
                    const SizedBox(width: 8),
                    _Chip(
                      icon: _paymentIcon,
                      label: _paymentLabel,
                      color: _paymentColor,
                    ),
                    if (data['payment_mode'] == 'momo' && (data['momo_number'] as String? ?? '').isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(data['momo_number'],
                            style: GoogleFonts.outfit(color: theme.secondaryText, fontSize: 11),
                            overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ],
                ),

                if (data['payment_mode'] == 'momo' && status != 'pending') ...[
                  const SizedBox(height: 6),
                  Text(
                    data['momo_paid'] == true || data['momo_simulated'] == true
                        ? (data['momo_test'] == true || data['momo_paid'] != true
                            ? 'Paiement MoMo de TEST : argent fictif'
                            : 'Payé par MoMo : ${data['momo_amount']} FCFA. En cas d\'annulation, le patient doit être remboursé.')
                        : "Pas payé dans l'application",
                    style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: data['momo_paid'] == true && data['momo_test'] != true
                            ? const Color(0xFF00A884)
                            : Colors.orange.shade800),
                  ),
                ],

                if ((data['delivery_address'] as String? ?? '').isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.location_on_outlined, size: 14, color: theme.secondaryText),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(data['delivery_address'],
                            style: GoogleFonts.outfit(color: theme.secondaryText, fontSize: 12),
                            overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ],

                if (data['requires_prescription'] == true || (data['prescription_id'] ?? '').toString().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  (data['prescription_id'] ?? '').toString().isEmpty
                      ? Text('⚠️ Ordonnance obligatoire, aucune jointe',
                          style: GoogleFonts.outfit(color: Colors.red, fontSize: 12, fontWeight: FontWeight.w700))
                      : TextButton.icon(
                          icon: const Icon(Icons.description_outlined, size: 16),
                          label: Text(data['requires_prescription'] == true ? 'Ordonnance obligatoire : voir' : 'Voir l\'ordonnance'),
                          onPressed: () => _openPrescription(context, data['prescription_id'].toString()),
                        ),
                ],

                // Action buttons (only for pending)
                if (status == 'pending') ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton3D.icon(
                          icon: const Icon(Icons.cancel_outlined, size: 16),
                          label: Text('Refuser', style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 13)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            side: const BorderSide(color: Colors.red),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          onPressed: () => _updateStatus(context, docId, 'cancelled'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton3D.icon(
                          icon: const Icon(Icons.check_rounded, size: 16),
                          label: Text('Confirmer', style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 13)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          onPressed: () => _updateStatus(context, docId, 'confirmed'),
                        ),
                      ),
                    ],
                  ),
                ],

                // Mark as delivered or open cashier (for confirmed)
                if (status == 'non_recupere') ...[
                  const SizedBox(height: 14),
                  Text('Client absent : le livreur rapporte la commande.',
                      style: GoogleFonts.outfit(fontSize: 12, color: const Color(0xFFE67E22), fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton3D.icon(
                      icon: const Icon(Icons.inventory_rounded, size: 16),
                      label: Text('Produit récupéré — remettre en stock',
                          style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 13)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE67E22),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      onPressed: () => _updateStatus(context, docId, 'cancelled'),
                    ),
                  ),
                ],
                if (status == 'confirmed' && (data['delivery_id'] ?? '').toString().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text('Course en cours : la remise se valide avec le code du patient.',
                      style: GoogleFonts.outfit(fontSize: 12, color: const Color(0xFF007560), fontWeight: FontWeight.w600)),
                  TextButton.icon(
                    icon: const Icon(Icons.delivery_dining, size: 16),
                    label: const Text('Voir ou changer le livreur'),
                    onPressed: () => context.pushNamed(AssignDeliveryWidget.routeName),
                  ),
                ],
                if (status == 'confirmed' && (data['delivery_id'] ?? '').toString().isEmpty) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton3D.icon(
                      icon: Icon(
                        data['delivery_mode'] != 'delivery' ? Icons.point_of_sale_rounded : Icons.person_search_rounded,
                        size: 16,
                      ),
                      label: Text(
                        data['delivery_mode'] != 'delivery'
                            ? 'Encaisser en caisse'
                            : 'Choisir un livreur',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00A884),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      onPressed: () {
                        if (data['delivery_mode'] != 'delivery') {
                          final q = data['quantity'];
                          final qty = q is int ? q : (int.tryParse(q?.toString() ?? '1') ?? 1);
                          PharmaWalletWidget.showDirectSaleModal(
                            context,
                            initialProductName: (data['medicine_name'] ?? '').toString(),
                            initialPrice: (data['unit_price'] ?? data['total_price'] ?? '').toString().replaceAll(RegExp(r'[^0-9.]'), ''),
                            initialQuantity: qty,
                            initialClientName: (data['patient_name'] ?? 'Patient').toString(),
                            initialPaymentMethod: _paymentLabel,
                            orderId: docId,
                          );
                        } else {
                          showLivreurSelector(context,
                              orderId: docId, orderData: data, pharmacyId: (data['pharmacy_id'] ?? '').toString());
                        }
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openPrescription(BuildContext context, String rxId) async {
    final doc = await FirebaseFirestore.instance.collection('prescriptions').doc(rxId).get();
    if (!doc.exists || !context.mounted) return;
    await PrescriptionViewModal.show(context, prescriptionId: rxId, prescriptionData: doc.data()!);
  }

  Future<bool> _updateStatus(BuildContext context, String id, String newStatus) async {
    final labels = {
      'confirmed': 'Commande confirmee',
      'cancelled': 'Commande refusee',
      'delivered': 'Commande marquee comme livree',
    };
    final colors = {
      'confirmed': const Color(0xFF00A884),
      'cancelled': Colors.red,
      'delivered': const Color(0xFF00A884),
    };
    void warn(String m) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m), backgroundColor: Colors.red));
      }
    }
    try {
      final ref = FirebaseFirestore.instance.collection('orders').doc(id);
      final order = (await ref.get()).data() ?? {};
      final current = (order['status'] ?? 'pending').toString();
      // Ordre imposé : en attente → confirmée → livrée ; refus possible avant livraison.
      const allowed = {
        'pending': ['confirmed', 'cancelled'],
        'confirmed': ['delivered', 'cancelled'],
        'non_recupere': ['cancelled'],
      };
      if (!(allowed[current]?.contains(newStatus) ?? false)) {
        warn('Action impossible : la commande est déjà « $current ».');
        return false;
      }
      // Livraison non récupérée : le stock n'est rendu qu'après retour effectif du produit.
      bool returnConfirmed = false;
      if (current == 'non_recupere' && newStatus == 'cancelled') {
        if (!context.mounted) return false;
        final back = await showDialog<bool>(
          context: context,
          builder: (dCtx) => AlertDialog(
            title: const Text('Retour du produit'),
            content: const Text('Le livreur a-t-il rapporté le produit à la pharmacie ?\n'
                'Il sera remis en stock et la commande annulée.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dCtx, false), child: const Text('Pas encore')),
              ElevatedButton(onPressed: () => Navigator.pop(dCtx, true), child: const Text('Oui, produit récupéré')),
            ],
          ),
        );
        if (back != true) return false;
        returnConfirmed = true;
      }
      final pharmacyId = (order['pharmacy_id'] ?? '').toString();
      final q = order['quantity'];
      final qty = q is num ? q.toInt() : (int.tryParse('${q ?? 1}') ?? 1);
      final reserved = order['stock_reserved'] == true;
      bool reserve = false, release = false;
      // Ordonnance : la pharmacie la consulte et l'atteste avant de confirmer.
      bool prescriptionChecked = false;
      final rxId = (order['prescription_id'] ?? '').toString();
      if (newStatus == 'confirmed' && (order['requires_prescription'] == true || rxId.isNotEmpty)) {
        if (rxId.isEmpty) {
          warn('Ordonnance obligatoire mais absente : refusez la commande.');
          return false;
        }
        if (!context.mounted) return false;
        final ok = await showDialog<bool>(
          context: context,
          builder: (dCtx) => AlertDialog(
            title: const Text('Ordonnance vérifiée ?'),
            content: const Text('Confirmez que vous avez consulté l\'ordonnance jointe et qu\'elle couvre ce produit.'),
            actions: [
              TextButton(onPressed: () => _openPrescription(dCtx, rxId), child: const Text('Voir l\'ordonnance')),
              TextButton(onPressed: () => Navigator.pop(dCtx, false), child: const Text('Annuler')),
              ElevatedButton(onPressed: () => Navigator.pop(dCtx, true), child: const Text('Ordonnance vérifiée')),
            ],
          ),
        );
        if (ok != true) return false;
        prescriptionChecked = true;
      }
      // À la confirmation, la pharmacie fixe le prix unitaire : le prix envoyé par le patient ne fait pas foi.
      int? confirmedUnit;
      if (newStatus == 'confirmed') {
        final prodRef = await PharmacyStockService.findProduct(pharmacyId,
            productId: order['medicine_id']?.toString(), name: order['medicine_name']?.toString());
        final prod = prodRef == null ? null : (await prodRef.get()).data();
        final rawP = prod?['price'] ?? prod?['prix'] ?? order['unit_price'];
        final suggested = rawP is num ? rawP.round() : (int.tryParse('${rawP ?? ''}'.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0);
        if (!context.mounted) return false;
        final ctrl = TextEditingController(text: suggested > 0 ? '$suggested' : '');
        final entered = await showDialog<int>(
          context: context,
          builder: (dCtx) => AlertDialog(
            title: const Text('Prix unitaire de la commande'),
            content: TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: 'Prix unitaire (FCFA) × $qty', border: const OutlineInputBorder()),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text('Annuler')),
              ElevatedButton(
                onPressed: () {
                  final v = int.tryParse(ctrl.text.trim());
                  if (v != null && v > 0) Navigator.pop(dCtx, v);
                },
                child: const Text('Confirmer'),
              ),
            ],
          ),
        );
        Future.delayed(const Duration(seconds: 1), ctrl.dispose); // après la fermeture
        if (entered == null) return false;
        confirmedUnit = entered;
      }
      if (newStatus == 'confirmed' && !reserved) {
        reserve = true;
      } else if (newStatus == 'cancelled' && reserved) {
        release = true;
      }
      final update = <String, dynamic>{
        'status': newStatus,
        if (returnConfirmed) 'return_confirmed': true,
        if (prescriptionChecked) 'prescription_checked': true,
        if (reserve) 'stock_reserved': true,
        if (release) 'stock_reserved': false,
        if (confirmedUnit != null) ...{
          'unit_price': confirmedUnit,
          'total_price': confirmedUnit * qty,
          'price_to_confirm': false,
          'price_confirmed_by_pharmacy': true,
        },
        'updated_at': FieldValue.serverTimestamp(),
      };
      if (reserve || release) {
        // Stock et commande enregistrés ensemble : aucune unité perdue en cas d'échec.
        final ok = await PharmacyStockService.adjust(pharmacyId,
            productId: order['medicine_id']?.toString(),
            name: order['medicine_name']?.toString(),
            delta: reserve ? -qty : qty,
            alsoWrite: (tx) => tx.update(ref, update));
        if (!ok) {
          if (reserve) {
            warn('Stock insuffisant ou produit introuvable dans votre catalogue.');
            return false;
          }
          // Annulation d'un produit retiré du catalogue : la commande est annulée quand même.
          await ref.update(update);
        }
      } else {
        await ref.update(update);
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(labels[newStatus] ?? 'Mis a jour'),
          backgroundColor: colors[newStatus] ?? Colors.grey,
        ));
      }
      return true;
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red));
      }
      return false;
    }
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.label, required this.color});
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 12),
            const SizedBox(width: 4),
            Text(label, style: GoogleFonts.outfit(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      );
}
