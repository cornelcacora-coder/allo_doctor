import '/components/document_download_helper.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/components/header_waves_background.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/flutter_flow/app_i18n.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/components/safe_product_image.dart';
import '/components/momo_pay_section.dart';
import '/backend/order_expiration_service.dart';
import '/index.dart';

class PatientOrdersWidget extends StatefulWidget {
  const PatientOrdersWidget({super.key});

  static const String routeName = 'PatientOrders';
  static const String routePath = '/patientOrders';

  @override
  State<PatientOrdersWidget> createState() => _PatientOrdersWidgetState();
}

class _PatientOrdersWidgetState extends State<PatientOrdersWidget>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    OrderExpirationService.checkAndCancelExpiredOrders(patientUid: currentUserUid);
    _tabController = TabController(length: 4, vsync: this);
    AppI18n.instance.addListener(_onLanguageChanged);
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    AppI18n.instance.removeListener(_onLanguageChanged);
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = currentUserUid;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
          flexibleSpace: const HeaderWavesBackground(),
        elevation: 2.0,
        leading: IconButton3D(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => context.safePop(),
        ),
        title: Text3D(child: Text(
          AppI18n.instance.t('my_orders'),
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontSize: 18.0,
            fontWeight: FontWeight.w600,
          ),
        )),
        centerTitle: true,
        actions: [
          IconButton3D(
            icon: const Icon(Icons.delivery_dining_rounded, color: Colors.white),
            tooltip: AppI18n.instance.t('track_deliveries'),
            onPressed: () => context.pushNamed(PatientDeliveryTrackingWidget.routeName),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: Colors.white,
          indicatorWeight: 3.0,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13),
          tabs: [
            Tab(text: AppI18n.instance.t('filter_all_f')),
            Tab(text: AppI18n.instance.t('tab_pending')),
            Tab(text: AppI18n.instance.t('tab_confirmed_f')),
            Tab(text: AppI18n.instance.t('filter_delivered_pl')),
          ],
        ),
      ),
      body: uid.isEmpty
          ? Center(
              child: Text('Connectez-vous avec votre compte patient.',
                  style: GoogleFonts.outfit(color: Colors.grey.shade700)),
            )
          // Une seule demande pour les quatre onglets, filtrée ensuite à l'écran.
          : StreamBuilder<QuerySnapshot>(
              stream: _ordersStream(uid),
              builder: (context, snapshot) => TabBarView(
                controller: _tabController,
                children: [
                  _buildOrdersList(snapshot, null),
                  _buildOrdersList(snapshot, 'pending'),
                  _buildOrdersList(snapshot, 'confirmed'),
                  _buildOrdersList(snapshot, 'delivered'),
                ],
              ),
            ),
    );
  }

  // Gardé d'un rafraîchissement à l'autre : le recréer relancerait le chargement sans fin.
  Stream<QuerySnapshot>? _orders;
  String _ordersUid = '';

  Stream<QuerySnapshot> _ordersStream(String uid) {
    if (_orders == null || _ordersUid != uid) {
      _ordersUid = uid;
      _orders = FirebaseFirestore.instance.collection('orders').where('patient_uid', isEqualTo: uid).snapshots();
    }
    return _orders!;
  }

  Widget _buildOrdersList(AsyncSnapshot<QuerySnapshot> snapshot, String? filterStatus) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Text(
                '${AppI18n.instance.t('error_loading_orders')}${snapshot.error}',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(color: Colors.red),
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        // Les plus récentes en premier.
        int time(QueryDocumentSnapshot d) {
          final t = (d.data() as Map<String, dynamic>)['created_at'];
          return t is Timestamp ? t.millisecondsSinceEpoch : 1 << 52;
        }
        final docs = snapshot.data!.docs
            .where((d) => filterStatus == null || (d.data() as Map<String, dynamic>)['status'] == filterStatus)
            .toList()
          ..sort((a, b) => time(b).compareTo(time(a)));

        if (docs.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.shopping_bag_outlined, size: 72, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text(
                    AppI18n.instance.t('no_order'),
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    filterStatus == null
                        ? AppI18n.instance.t('no_order_placed')
                        : AppI18n.instance.t('no_order_status'),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView3D.separated(
          padding: const EdgeInsets.all(16.0),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 14.0),
          itemBuilder: (context, index) {
            final data = docs[index].data() as Map<String, dynamic>;
            final orderId = docs[index].id;
            return _buildOrderCard(context, orderId, data);
          },
        );
  }

  Widget _buildOrderCard(BuildContext context, String orderId, Map<String, dynamic> data) {
    final status = (data['status'] as String?) ?? 'pending';
    final medicineName = (data['medicine_name'] as String?) ?? AppI18n.instance.t('medicine_default');
    final medicineCover = (data['medicine_cover'] as String?) ?? '';
    final pharmacyName = (data['pharmacy_name'] as String?) ?? 'Pharmacie';
    final pharmacyPhone = (data['pharmacy_phone'] as String?) ?? '';
    final qty = data['quantity'] ?? 1;
    final totalPrice = data['total_price'] ?? data['unit_price'] ?? '0';
    final deliveryMode = (data['delivery_mode'] as String?) ?? 'pickup';
    final deliveryAddress = (data['delivery_address'] as String?) ?? '';
    final createdAt = data['created_at'];

    String dateStr = '';
    if (createdAt is Timestamp) {
      final dt = createdAt.toDate();
      dateStr = '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} à ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }

    Color statusColor;
    Color statusBg;
    String statusLabel;
    IconData statusIcon;

    switch (status) {
      case 'confirmed':
        statusColor = const Color(0xFF007560);
        statusBg = const Color(0xFFE8F0FE);
        statusLabel = AppI18n.instance.t('status_confirmed_prep');
        statusIcon = Icons.autorenew;
        break;
      case 'delivered':
        statusColor = const Color(0xFF00A884);
        statusBg = const Color(0xFFE8F8F1);
        statusLabel = AppI18n.instance.t('status_delivered_ready');
        statusIcon = Icons.check_circle_outline;
        break;
      case 'cancelled':
        statusColor = Colors.red.shade700;
        statusBg = Colors.red.shade50;
        statusLabel = AppI18n.instance.t('status_cancelled');
        statusIcon = Icons.cancel_outlined;
        break;
      case 'pending':
      default:
        statusColor = Colors.orange.shade800;
        statusBg = Colors.orange.shade50;
        statusLabel = AppI18n.instance.t('status_pending_val');
        statusIcon = Icons.hourglass_top_rounded;
        break;
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: ID + Status badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${AppI18n.instance.t('order_prefix')}${orderId.length > 8 ? orderId.substring(0, 8).toUpperCase() : orderId}',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade700,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: statusColor.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 13, color: statusColor),
                    const SizedBox(width: 4),
                    Text(
                      statusLabel,
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 20),

          // Product details
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SafeProductImage(
                imageUrl: medicineCover,
                width: 60.0,
                height: 60.0,
                borderRadius: BorderRadius.circular(10.0),
                fit: BoxFit.cover,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      medicineName,
                      style: GoogleFonts.outfit(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF0F8A7E),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${AppI18n.instance.t('pharmacy_prefix')}$pharmacyName',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${AppI18n.instance.t('quantity_label')}: $qty  •  Total: $totalPrice FCFA',
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF007560),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          // Mode livraison & date
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F9FA),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  deliveryMode == 'delivery' ? Icons.delivery_dining : Icons.storefront,
                  size: 16,
                  color: const Color(0xFF007560),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    deliveryMode == 'delivery'
                        ? '${AppI18n.instance.t('delivery_prefix')}${deliveryAddress.isNotEmpty ? deliveryAddress : AppI18n.instance.t('at_home')}'
                        : AppI18n.instance.t('pickup_in_pharma'),
                    style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade800),
                  ),
                ),
              ],
            ),
          ),

          if (dateStr.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  dateStr,
                  style: GoogleFonts.outfit(fontSize: 11, color: Colors.grey.shade500),
                ),
                if (pharmacyPhone.isNotEmpty)
                  Text(
                    '${AppI18n.instance.t('tel_prefix')}$pharmacyPhone',
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF007560),
                    ),
                  ),
              ],
            ),
          ],

          MomoPaySection(orderId: orderId, order: data),

          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton3D.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF007560),
                side: const BorderSide(color: Color(0xFF007560)),
                padding: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              icon: const Icon(Icons.print_outlined, size: 16),
              label: Text(
                AppI18n.instance.t('print_receipt'),
                style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              onPressed: () {
                DocumentDownloadHelper.downloadOrderReceipt(
                  context,
                  orderId: orderId,
                  productName: medicineName,
                  pharmacyName: pharmacyName,
                  totalPrice: totalPrice,
                  quantity: qty,
                  deliveryMode: deliveryMode,
                  paymentMode: (data['payment_mode'] as String?) ?? 'momo',
                  momoNumber: (data['momo_number'] as String?),
                  deliveryAddress: deliveryAddress,
                  clientName: (data['patient_name'] as String?) ?? 'Patient',
                  dateStr: dateStr,
                );
              },
            ),
          ),

          if (deliveryMode == 'delivery') ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton3D.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF007560),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: const Icon(Icons.location_searching_rounded, size: 16),
                label: Text(
                  AppI18n.instance.t('track_delivery'),
                  style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold),
                ),
                onPressed: () {
                  final delId = (data['delivery_id'] as String?) ?? '';
                  if (delId.isNotEmpty) {
                    context.pushNamed(
                      DeliveryTrackingWidget.routeName,
                      queryParameters: {'deliveryId': delId},
                    );
                  } else {
                    context.pushNamed(PatientDeliveryTrackingWidget.routeName);
                  }
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
