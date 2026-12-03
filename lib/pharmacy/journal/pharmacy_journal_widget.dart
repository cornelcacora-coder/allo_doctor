import 'package:cloud_firestore/cloud_firestore.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/components/header_waves_background.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/components/document_download_helper.dart';
import '/backend/pharmacy_balance.dart';
import '/flutter_flow/app_i18n.dart';
import '/flutter_flow/flutter_flow_theme.dart';

/// Journal des Documents & Opérations pour la Pharmacie :
/// regroupe Tout, Ventes comptoir, Commandes en ligne, Ordonnances et Retraits.
class PharmacyJournalWidget extends StatefulWidget {
  const PharmacyJournalWidget({super.key});

  @override
  State<PharmacyJournalWidget> createState() => _PharmacyJournalWidgetState();
}

class _PharmacyJournalWidgetState extends State<PharmacyJournalWidget> {
  String _filterType = 'all'; // 'all' | 'vente_directe' | 'commande' | 'ordonnance' | 'retrait'
  Stream<QuerySnapshot<Map<String, dynamic>>>? _transStream;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _ordersStream;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _presStream;

  @override
  void initState() {
    super.initState();
    final uid = currentUserUid;
    if (uid.isNotEmpty) {
      _transStream = FirebaseFirestore.instance
          .collection('transactions')
          .where('pharmacy_id', isEqualTo: uid)
          .snapshots();
      _ordersStream = FirebaseFirestore.instance
          .collection('orders')
          .where('pharmacy_id', isEqualTo: uid)
          .snapshots();
      _presStream = FirebaseFirestore.instance
          .collection('prescriptions')
          .where('pharmacy_uid', isEqualTo: uid)
          .snapshots();
    }
  }

  double _toDouble(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString() ?? '0') ?? 0.0;
  }

  int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '1') ?? 1;
  }

  String _statusLabel(String st) {
    if (st == 'pending') return ' • En attente';
    if (st == 'confirmed') return ' • Confirmée';
    if (st == 'in_preparation' || st == 'preparing') return ' • En préparation';
    if (st == 'out_for_delivery') return ' • En livraison';
    if (st == 'delivered' || st == 'livré' || st == 'livrée') return ' • Livrée';
    if (st == 'completed') return ' • Terminée';
    if (st == 'cancelled' || st == 'canceled' || st == 'annulé' || st == 'annulée') {
      return ' • Annulée';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppI18n.instance,
      builder: (context, _) {
        final theme = FlutterFlowTheme.of(context);
        return Scaffold(
          backgroundColor: theme.primaryBackground,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
          flexibleSpace: const HeaderWavesBackground(),
            elevation: 2,
            leading: IconButton3D(
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Text3D(child: Text(
              AppI18n.instance.t('doc_journal_title'),
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            )),
          ),
          body: currentUserUid.isEmpty
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF007560)))
              : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _transStream,
                  builder: (context, transSnap) {
                    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: _ordersStream,
                      builder: (context, ordersSnap) {
                        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                          stream: _presStream,
                          builder: (context, presSnap) {
                            if ((transSnap.connectionState == ConnectionState.waiting && !transSnap.hasData) ||
                                (ordersSnap.connectionState == ConnectionState.waiting && !ordersSnap.hasData)) {
                              return const Center(
                                child: CircularProgressIndicator(color: Color(0xFF007560)),
                              );
                            }

                            final transDocs = transSnap.data?.docs ?? [];
                            final orderDocs = ordersSnap.data?.docs ?? [];
                            final presDocs = presSnap.data?.docs ?? [];

                            final List<Map<String, dynamic>> combinedList = [];
                            final Set<String> seenOrderIds = {};

                            for (final doc in transDocs) {
                              final d = Map<String, dynamic>.from(doc.data());
                              d['doc_id'] = doc.id;
                              final oid = d['order_id'] as String?;
                              if (oid != null && oid.isNotEmpty) {
                                seenOrderIds.add(oid);
                                final matchedOrder = orderDocs.where((o) => o.id == oid).firstOrNull;
                                if (matchedOrder != null) {
                                  final st = (matchedOrder.data()['status'] as String?) ?? '';
                                  final prod = (d['product_name'] as String?) ?? '';
                                  d['title'] = (prod.isNotEmpty
                                          ? prod
                                          : 'Commande #${oid.substring(0, oid.length > 5 ? 5 : oid.length).toUpperCase()}') +
                                      _statusLabel(st);
                                }
                              }
                              combinedList.add(d);
                            }

                            for (final doc in orderDocs) {
                              if (seenOrderIds.contains(doc.id)) continue;
                              final d = Map<String, dynamic>.from(doc.data());
                              final orderStatus = (d['status'] as String?) ?? '';
                              final orderType = (d['order_type'] as String?) ?? '';
                              if (orderType != 'comptoir') {
                                d['doc_id'] = doc.id;
                                d['type'] = 'commande';
                                d['title'] =
                                    'Commande #${doc.id.substring(0, doc.id.length > 5 ? 5 : doc.id.length).toUpperCase()}${_statusLabel(orderStatus)}';
                                d['amount'] = _toDouble(d['total_price']);
                                combinedList.add(d);
                              }
                            }

                            final cashed = cashedSources(transDocs.map((d) => d.data()));
                            for (final doc in presDocs) {
                              final d = Map<String, dynamic>.from(doc.data());
                              if (cashed.contains(doc.id) || cashed.contains((d['order_id'] ?? '').toString())) continue;
                              final status = (d['status'] as String?) ?? '';
                              final isDelivered = status == 'delivered' ||
                                  status == 'livré' ||
                                  status == 'livrée' ||
                                  status == 'completed';
                              if (!isDelivered) continue;
                              d['doc_id'] = doc.id;
                              d['type'] = 'ordonnance';
                              d['title'] =
                                  'Ordonnance #${doc.id.substring(0, doc.id.length > 5 ? 5 : doc.id.length).toUpperCase()}';
                              d['amount'] = _toDouble(d['total_price'] ?? d['amount']);
                              combinedList.add(d);
                            }

                            final filteredList = combinedList.where((item) {
                              if (_filterType == 'all') return true;
                              return item['type'] == _filterType;
                            }).toList();

                            filteredList.sort((a, b) {
                              final tA = a['createdAt'] ?? a['created_at'];
                              final tB = b['createdAt'] ?? b['created_at'];
                              if (tA is Timestamp && tB is Timestamp) return tB.compareTo(tA);
                              return 0;
                            });

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        AppI18n.instance.t('ph_tx_history'),
                                        style: GoogleFonts.outfit(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: theme.secondaryText,
                                          letterSpacing: 0.8,
                                        ),
                                      ),
                                      Text(
                                        '${filteredList.length} ${AppI18n.instance.t('ph_operations')}',
                                        style: GoogleFonts.outfit(fontSize: 12, color: theme.secondaryText),
                                      ),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: [
                                        _buildFilterChip('all', '${AppI18n.instance.t('ph_period_all')} (${combinedList.length})'),
                                        const SizedBox(width: 8),
                                        _buildFilterChip('vente_directe', AppI18n.instance.t('ph_filter_counter_sales')),
                                        const SizedBox(width: 8),
                                        _buildFilterChip('commande', AppI18n.instance.t('ph_filter_online_orders')),
                                        const SizedBox(width: 8),
                                        _buildFilterChip('ordonnance', AppI18n.instance.t('ph_chart_rx')),
                                        const SizedBox(width: 8),
                                        _buildFilterChip('retrait', AppI18n.instance.t('ph_withdrawals')),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Expanded(
                                  child: filteredList.isEmpty
                                      ? Center(
                                          child: Padding(
                                            padding: const EdgeInsets.all(24),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(Icons.receipt_outlined, size: 48, color: Colors.grey),
                                                const SizedBox(height: 12),
                                                Text(
                                                  AppI18n.instance.t('ph_no_tx_found'),
                                                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15),
                                                ),
                                              ],
                                            ),
                                          ),
                                        )
                                      : ListView3D.separated(
                                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                                          itemCount: filteredList.length,
                                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                                          itemBuilder: (ctx, i) => _buildRow(filteredList[i], ctx),
                                        ),
                                ),
                              ],
                            );
                          },
                        );
                      },
                    );
                  },
                ),
        );
      },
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

  Widget _buildRow(Map<String, dynamic> item, BuildContext context) {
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
                        style: GoogleFonts.outfit(
                          fontSize: 10,
                          color: FlutterFlowTheme.of(context).secondaryText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (item['client_name'] != null && item['client_name'].toString().isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '· ${item['client_name']}',
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            color: FlutterFlowTheme.of(context).secondaryText,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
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
