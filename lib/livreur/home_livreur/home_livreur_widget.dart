import '/components/nav_bar_livreur_widget.dart';
import '/components/verification_pending_banner.dart';
import '/backend/pharmacy_delivery_service.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/components/header_waves_background.dart';
import '/components/log_out_widget.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/auth/role_guard.dart';
import '/livreur/delivery_tracking/delivery_tracking_widget.dart';

class HomeLivreurWidget extends StatefulWidget {
  const HomeLivreurWidget({super.key});

  static const String routeName = 'HomeLivreur';
  static const String routePath = '/homeLivreur';

  @override
  State<HomeLivreurWidget> createState() => _HomeLivreurWidgetState();
}

class _HomeLivreurWidgetState extends State<HomeLivreurWidget>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? _livreurId;
  String _livreurName = '';
  bool _isOnline = true;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadLivreur();
  }

  Future<void> _loadLivreur() async {
    final uid = currentUserUid;
    try {
      await guardRole(context, 'livreur');
      final doc = await FirebaseFirestore.instance
          .collection('livreurs')
          .doc(uid)
          .get();
      if (mounted) {
        setState(() {
          _livreurId = uid;
          _livreurName = doc.data()?['name'] ?? currentUserDisplayName ?? 'Livreur';
          _isOnline = doc.data()?['is_online'] ?? false;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() { _livreurId = uid; _loading = false; });
    }
  }

  Future<void> _toggleOnline(bool val) async {
    setState(() => _isOnline = val);
    await FirebaseFirestore.instance
        .collection('livreurs')
        .doc(_livreurId)
        .update({'is_online': val, 'updated_at': FieldValue.serverTimestamp()});
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                Column(
                  children: [

                _buildHeader(),
                _buildTabBar(),
                const VerificationPendingBanner(),
                Expanded(child: _buildTabViews()),
                                ],
                ),
                Align(
                  alignment: const AlignmentDirectional(0.0, 1.0),
                  child: const NavBarLivreurWidget(),
                ),
              ],
            ),
    );
  }

  Widget _buildHeader() {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: Stack(children: [
        const Positioned.fill(child: HeaderWavesBackground()),
        SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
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
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Bonjour,', style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13)),
                        Text(_livreurName, style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      Text(
                        _isOnline ? 'En ligne' : 'Hors ligne',
                        style: GoogleFonts.outfit(
                          color: _isOnline ? const Color(0xFF69F0AE) : Colors.white54,
                          fontSize: 11, fontWeight: FontWeight.w600,
                        ),
                      ),
                      Switch(
                        value: _isOnline, onChanged: _toggleOnline,
                        activeThumbColor: const Color(0xFF69F0AE),
                        inactiveThumbColor: Colors.white38,
                        inactiveTrackColor: Colors.white12,
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () async {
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
                              child: const LogOutWidget(),
                            ),
                          );
                        },
                      );
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 38.0,
                      height: 38.0,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                      child: const Icon(Icons.logout_rounded, color: Colors.white, size: 20.0),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('deliveries').where('livreur_id', isEqualTo: _livreurId).snapshots(),
                builder: (ctx, snap) {
                  final docs = snap.data?.docs ?? [];
                  final enCours = docs.where((d) => (d.data() as Map)['status'] == 'in_progress').length;
                  final terminees = docs.where((d) => (d.data() as Map)['status'] == 'delivered').length;
                  return Row(
                    children: [
                      _StatCard('En cours', enCours.toString(), Icons.directions_bike),
                      const SizedBox(width: 10),
                      _StatCard('Livr\u00e9es', terminees.toString(), Icons.check_circle_outline),
                      const SizedBox(width: 10),
                      _StatCard('Total', docs.length.toString(), Icons.bar_chart_rounded),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
      ]),
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: const Color(0xFF007560),
      child: TabBar(
        controller: _tabController,
        indicatorColor: Colors.white,
        indicatorWeight: 3,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white54,
        labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 12),
        tabs: const [Tab(text: 'Disponibles'), Tab(text: 'En cours'), Tab(text: 'Non récup.'), Tab(text: 'Historique')],
      ),
    );
  }

  Widget _buildTabViews() {
    return TabBarView(
      controller: _tabController,
      children: [
        _isOnline
            ? _DeliveryList(livreurId: _livreurId ?? '', statusFilter: 'pending_pickup', showAcceptButton: true, emptyMessage: 'Aucune livraison disponible', emptyIcon: Icons.inbox_outlined)
            : Center(child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Vous êtes hors ligne. Passez en ligne pour recevoir les offres de livraison.',
                    textAlign: TextAlign.center, style: GoogleFonts.outfit(fontSize: 14, color: Colors.grey.shade600)),
              )),
        _DeliveryList(livreurId: _livreurId ?? '', statusFilter: 'in_progress', emptyMessage: 'Aucune livraison en cours', emptyIcon: Icons.directions_bike_outlined),
        _DeliveryList(livreurId: _livreurId ?? '', statusFilter: 'non_recupere', emptyMessage: 'Aucune livraison non récupérée', emptyIcon: Icons.hourglass_empty_rounded),
        _DeliveryList(livreurId: _livreurId ?? '', statusFilter: 'delivered', emptyMessage: 'Aucune livraison termin\u00e9e', emptyIcon: Icons.done_all),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard(this.label, this.value, this.icon);
  final String label; final String value; final IconData icon;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Card3D(child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
      child: Column(children: [
        Icon(icon, color: Colors.white, size: 20),
        const SizedBox(height: 4),
        Text(value, style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        Text(label, style: GoogleFonts.outfit(color: Colors.white70, fontSize: 11)),
      ]),
    )),
  );
}

class _DeliveryList extends StatelessWidget {
  const _DeliveryList({required this.livreurId, required this.statusFilter, this.showAcceptButton = false, required this.emptyMessage, required this.emptyIcon});
  final String livreurId; final String statusFilter; final bool showAcceptButton; final String emptyMessage; final IconData emptyIcon;

  Stream<QuerySnapshot> get _stream {
    if (statusFilter == 'pending_pickup') {
      return FirebaseFirestore.instance
          .collection('deliveries')
          // Offres libres ou réservées à ce livreur uniquement.
          .where(Filter.and(
            Filter('status', isEqualTo: 'pending_pickup'),
            Filter.or(Filter('livreur_id', isNull: true), Filter('livreur_id', isEqualTo: livreurId)),
          ))
          .snapshots();
    }
    return FirebaseFirestore.instance
        .collection('deliveries')
        .where('livreur_id', isEqualTo: livreurId)
        .where('status', isEqualTo: statusFilter)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: _stream,
      builder: (ctx, snap) {
        if (snap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Erreur de chargement : ${snap.error}',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(color: Colors.red.shade700, fontSize: 13),
              ),
            ),
          );
        }
        if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final rawDocs = snap.data?.docs ?? [];
        final docs = rawDocs.where((d) {
          final data = d.data() as Map<String, dynamic>;
          if (statusFilter == 'pending_pickup') {
            final lId = data['livreur_id'] as String?;
            return lId == null || lId.isEmpty || lId == livreurId;
          }
          return true;
        }).toList()
          ..sort((a, b) {
            final ta = (a.data() as Map<String, dynamic>)['created_at'];
            final tb = (b.data() as Map<String, dynamic>)['created_at'];
            final da = ta is Timestamp ? ta.toDate() : DateTime(2000);
            final db = tb is Timestamp ? tb.toDate() : DateTime(2000);
            return db.compareTo(da);
          });

        if (docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(emptyIcon, size: 64, color: Colors.grey.shade300),
                const SizedBox(height: 12),
                Text(emptyMessage, style: GoogleFonts.outfit(color: Colors.grey.shade500, fontSize: 15)),
              ],
            ),
          );
        }
        return ListView3D.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final doc = docs[i];
            return _DeliveryCard(
              docId: doc.id,
              data: doc.data() as Map<String, dynamic>,
              livreurId: livreurId,
              showAcceptButton: showAcceptButton,
            );
          },
        );
      },
    );
  }
}

class _DeliveryCard extends StatelessWidget {
  const _DeliveryCard({required this.docId, required this.data, required this.livreurId, this.showAcceptButton = false});
  final String docId; final Map<String, dynamic> data; final String livreurId; final bool showAcceptButton;

  Color get _sc { switch(data['status']) { case 'in_progress': return const Color(0xFF007560); case 'delivered': return const Color(0xFF00A884); case 'non_recupere': return const Color(0xFFE67E22); default: return Colors.orange.shade700; } }
  String get _sl { switch(data['status']) { case 'in_progress': return 'En cours'; case 'delivered': return 'Livraison reçue ✓'; case 'non_recupere': return 'Non récupérée'; default: return 'À récupérer'; } }

  @override
  Widget build(BuildContext context) {
    final ts = data['created_at'] as Timestamp?;
    final dateStr = ts != null ? '${ts.toDate().day.toString().padLeft(2,'0')}/${ts.toDate().month.toString().padLeft(2,'0')}/${ts.toDate().year}' : '';
    // Course close : les coordonnées du patient ne sont plus affichées.
    final active = data['status'] == 'pending_pickup' || data['status'] == 'in_progress';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0, 2))]),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(color: _sc.withValues(alpha: 0.08), borderRadius: const BorderRadius.vertical(top: Radius.circular(16))),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Row(children: [
              Icon(Icons.local_shipping_outlined, color: _sc, size: 16),
              const SizedBox(width: 6),
              Text('#${docId.length > 8 ? docId.substring(0,8).toUpperCase() : docId}', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: _sc, fontSize: 14)),
            ]),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(color: _sc.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: _sc.withValues(alpha: 0.3))),
              child: Text(_sl, style: GoogleFonts.outfit(color: _sc, fontSize: 11, fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
        Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (data['livreur_id'] == livreurId) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFA5D6A7)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified_rounded, size: 16, color: Color(0xFF007560)),
                  const SizedBox(width: 6),
                  Text(
                    'Assignée spécialement à vous par la pharmacie',
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF007560),
                    ),
                  ),
                ],
              ),
            ),
            if ((data['status'] ?? '') == 'pending_pickup')
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => refuseAssignedDelivery(context, docId, data),
                  icon: const Icon(Icons.close_rounded, size: 16, color: Colors.red),
                  label: Text('Refuser cette course', style: GoogleFonts.outfit(color: Colors.red, fontSize: 12)),
                ),
              ),
          ],
          // Avant acceptation et après clôture : ni nom ni adresse exacte, seulement le secteur.
          if (data['livreur_id'] == livreurId && active)
            _InfoRow(icon: Icons.person_outline, label: 'Patient', value: data['patient_name'] ?? 'Patient'),
          const SizedBox(height: 6),
          _InfoRow(icon: Icons.medication_outlined, label: 'Produit', value: '${data['medicine_name'] ?? ''} \u00d7 ${data['quantity'] ?? 1}'),
          const SizedBox(height: 6),
          data['livreur_id'] == livreurId && active
              ? _InfoRow(icon: Icons.location_on_outlined, label: 'Adresse', value: data['delivery_address'] ?? 'N/A')
              : _InfoRow(icon: Icons.location_on_outlined, label: 'Secteur', value: deliveryZone(data)),
          const SizedBox(height: 6),
          _InfoRow(icon: Icons.storefront_outlined, label: 'Pharmacie', value: data['pharmacy_name'] ?? ''),
          if (dateStr.isNotEmpty) ...[const SizedBox(height: 6), _InfoRow(icon: Icons.access_time, label: 'Date', value: dateStr)],
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: const Color(0xFFF0F4FF), borderRadius: BorderRadius.circular(10)),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Total', style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600)),
              Text('${data['total_price'] ?? '0'} FCFA', style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF007560))),
            ]),
          ),
          if (showAcceptButton) ...[
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: ElevatedButton3D.icon(
              icon: const Icon(Icons.check_rounded, size: 16),
              label: Text('Signer la prise en charge', style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 13)),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF007560), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: () => _openSigning(context),
            )),
          ],
          if (data['status'] == 'in_progress') ...[
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: OutlinedButton3D.icon(
                icon: const Icon(Icons.map_outlined, size: 16),
                label: Text('Voir suivi', style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 13)),
                style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF007560), side: const BorderSide(color: Color(0xFF007560)), padding: const EdgeInsets.symmetric(vertical: 10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                onPressed: () => context.pushNamed(DeliveryTrackingWidget.routeName, queryParameters: {'deliveryId': docId}),
              )),
              const SizedBox(width: 10),
              Expanded(flex: 2, child: ElevatedButton3D.icon(
                icon: const Icon(Icons.done_all, size: 16),
                label: Text('Signer l\'étape suivante', style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 13)),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00A884), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                onPressed: () => _openSigning(context),
              )),
            ]),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton3D.icon(
                icon: const Icon(Icons.hourglass_empty_rounded, size: 16),
                label: Text('Client absent / Non récupérée', style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 12.5)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFE67E22),
                  side: const BorderSide(color: Color(0xFFE67E22)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => _markNotCollected(context),
              ),
            ),
          ],
        ])),
      ]),
    );
  }

  /// Les étapes de livraison se signent sur la page de suivi.
  void _openSigning(BuildContext context) =>
      context.pushNamed(DeliveryTrackingWidget.routeName, queryParameters: {'deliveryId': docId});

  Future<void> _markNotCollected(BuildContext context) async {
    try {
      await markDeliveryNotCollected(docId, Map<String, dynamic>.from(data));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Livraison marquée comme Non récupérée'), backgroundColor: Color(0xFFE67E22)),
        );
      }
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red));
    }
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});
  final IconData icon; final String label; final String value;
  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Icon(icon, size: 14, color: Colors.grey.shade500), const SizedBox(width: 6),
    Text('$label : ', style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade500, fontWeight: FontWeight.w500)),
    Expanded(child: Text(value, style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade800, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)),
  ]);
}

/// Secteur affiché avant acceptation : jamais l'adresse exacte.
String deliveryZone(Map<String, dynamic> d) {
  final zone = (d['delivery_zone'] ?? d['city'] ?? '').toString().trim();
  if (zone.isNotEmpty) return zone;
  final parts = (d['delivery_address'] ?? '').toString().split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  return parts.length > 1 ? parts.last : 'Communiqué après acceptation';
}

/// Le livreur refuse une course que la pharmacie lui avait attribuée : elle redevient libre.
Future<void> refuseAssignedDelivery(BuildContext context, String deliveryId, Map<String, dynamic> d) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Refuser cette course ?'),
      content: const Text('La pharmacie sera prévenue et la course sera proposée aux autres livreurs.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
        ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Refuser')),
      ],
    ),
  );
  if (ok != true) return;
  try {
    await FirebaseFirestore.instance.collection('deliveries').doc(deliveryId).update({
      'livreur_id': null,
      'refused_by': FieldValue.arrayUnion([currentUserUid]),
      'updated_at': FieldValue.serverTimestamp(),
    });
    final pharmacyId = (d['pharmacy_id'] ?? '').toString();
    if (pharmacyId.isNotEmpty) {
      await FirebaseFirestore.instance.collection('notifications').add({
        'recipient_uid': pharmacyId,
        'user_uid': pharmacyId,
        'title': '🚫 Course refusée',
        'message': '${currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Le livreur'} a refusé la livraison '
            '${d['medicine_name'] ?? ''}. Elle est de nouveau proposée aux livreurs en ligne.',
        'type': 'delivery',
        'is_read': false,
        'created_at': Timestamp.now(),
      });
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red));
    }
  }
}
