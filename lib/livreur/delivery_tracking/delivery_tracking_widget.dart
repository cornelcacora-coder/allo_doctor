import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/livreur/home_livreur/home_livreur_widget.dart';

/// Page de suivi de livraison en temps reel.
/// Accessible au patient et au livreur.
class DeliveryTrackingWidget extends StatelessWidget {
  const DeliveryTrackingWidget({super.key, required this.deliveryId});

  static const String routeName = 'DeliveryTracking';
  static const String routePath = '/deliveryTracking';

  final String deliveryId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF00583A),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => context.safePop(),
        ),
        title: Text('Suivi de Livraison', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17)),
        centerTitle: true,
      ),
      body: deliveryId.isNotEmpty
          ? StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('deliveries').doc(deliveryId).snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (!snap.hasData || !snap.data!.exists) {
                  return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.search_off_rounded, size: 72, color: Colors.grey),
                    const SizedBox(height: 12),
                    Text('Livraison introuvable', style: GoogleFonts.outfit(fontSize: 16, color: Colors.grey)),
                  ]));
                }
                final data = snap.data!.data() as Map<String, dynamic>;
                return _buildTracking(context, snap.data!.id, data);
              },
            )
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('deliveries')
                  .where('livreur_id', isEqualTo: currentUserUid)
                  .where('status', isEqualTo: 'in_progress')
                  .snapshots(),
              builder: (context, querySnap) {
                if (querySnap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = querySnap.data?.docs ?? [];
                if (docs.isNotEmpty) {
                  final data = docs.first.data() as Map<String, dynamic>;
                  return _buildTracking(context, docs.first.id, data);
                }
                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('deliveries')
                      .where('livreur_id', isEqualTo: currentUserUid)
                      .where('status', isEqualTo: 'pending_pickup')
                      .snapshots(),
                  builder: (context, pendingSnap) {
                    if (pendingSnap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final pDocs = pendingSnap.data?.docs ?? [];
                    if (pDocs.isNotEmpty) {
                      final data = pDocs.first.data() as Map<String, dynamic>;
                      return _buildTracking(context, pDocs.first.id, data);
                    }
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: const Color(0xFF007560).withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.directions_bike_rounded,
                                size: 64,
                                color: Color(0xFF007560),
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Aucune course en cours',
                              style: GoogleFonts.outfit(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1E293B),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Vous n\'avez actuellement aucune livraison active à suivre.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.outfit(
                                fontSize: 14,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 24),
                            ElevatedButton.icon(
                              onPressed: () => context.pushNamed(HomeLivreurWidget.routeName),
                              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                              label: Text(
                                'Voir les courses disponibles',
                                style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF007560),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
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
    );
  }

  Widget _buildTracking(BuildContext context, String docId, Map<String, dynamic> data) {
    final status = data['status'] as String? ?? 'pending_pickup';
    final steps = [
      _TrackStep('Commande confirmee', 'La pharmacie a prepare votre commande', Icons.inventory_2_outlined, 'pending_pickup', true),
      _TrackStep('Livreur assigne', 'Un livreur a accepte votre livraison', Icons.person_pin_circle_outlined, 'in_progress', status == 'in_progress' || status == 'delivered'),
      _TrackStep('En route', 'Votre commande est en chemin', Icons.directions_bike_outlined, 'in_progress', status == 'in_progress' || status == 'delivered'),
      _TrackStep('Livree', 'Votre commande a ete livree', Icons.check_circle_outline, 'delivered', status == 'delivered'),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Status banner
        _StatusBanner(status: status),
        const SizedBox(height: 16),

        // Boutons de confirmation pour le livreur
        _LivreurActionSection(docId: docId, data: data),

        // Order info card
        _buildInfoCard(data),
        const SizedBox(height: 20),

        // Timeline
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Etapes de livraison', style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.bold, color: const Color(0xFF00583A))),
            const SizedBox(height: 16),
            ...steps.asMap().entries.map((entry) => _buildStep(entry.key, entry.value, steps.length)),
          ]),
        ),
        const SizedBox(height: 20),

        // Livreur info
        if (data['livreur_name'] != null) _buildLivreurCard(data),
      ]),
    );
  }

  Widget _buildInfoCard(Map<String, dynamic> data) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.receipt_long_outlined, color: Color(0xFF00583A), size: 18),
          const SizedBox(width: 8),
          Text('Commande', style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.bold, color: const Color(0xFF00583A))),
        ]),
        const Divider(height: 20),
        _Row('Medicament', data['medicine_name'] ?? '-'),
        const SizedBox(height: 6),
        _Row('Quantite', '${data['quantity'] ?? 1}'),
        const SizedBox(height: 6),
        _Row('Total', '${data['total_price'] ?? '0'} FCFA'),
        const SizedBox(height: 6),
        _Row('Pharmacie', data['pharmacy_name'] ?? '-'),
        const SizedBox(height: 6),
        _Row('Adresse livraison', data['delivery_address'] ?? '-'),
        if (data['signature_confirmed'] == true || data['signed_by'] != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFA5D6A7)),
            ),
            child: Row(
              children: [
                const Icon(Icons.verified_rounded, color: Color(0xFF2E7D32), size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Réceptionné & signé par : ${data['signed_by'] ?? 'Client'}',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1B5E20),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ]),
    );
  }

  Widget _buildLivreurCard(Map<String, dynamic> data) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))]),
      child: Row(children: [
        Container(width: 48, height: 48, decoration: BoxDecoration(color: const Color(0xFFE8F7F2), shape: BoxShape.circle),
          child: const Icon(Icons.delivery_dining, color: Color(0xFF00583A), size: 26)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Votre livreur', style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade500)),
          Text(data['livreur_name'] ?? 'Livreur', style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.bold, color: const Color(0xFF1A1A2E))),
          if ((data['livreur_phone'] as String? ?? '').isNotEmpty)
            Text(data['livreur_phone'], style: GoogleFonts.outfit(fontSize: 12, color: const Color(0xFF00583A))),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(color: const Color(0xFFE8F7F2), borderRadius: BorderRadius.circular(20)),
          child: Row(children: [
            const Icon(Icons.star_rounded, color: Color(0xFFFFC107), size: 14),
            const SizedBox(width: 4),
            Text('Livreur', style: GoogleFonts.outfit(fontSize: 11, color: const Color(0xFF00583A), fontWeight: FontWeight.w600)),
          ]),
        ),
      ]),
    );
  }

  Widget _buildStep(int index, _TrackStep step, int total) {
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Column(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: step.done ? const Color(0xFF00583A) : Colors.grey.shade200,
              shape: BoxShape.circle,
            ),
            child: Icon(step.icon, color: step.done ? Colors.white : Colors.grey.shade400, size: 18),
          ),
          if (index < total - 1) Expanded(child: Container(width: 2, color: step.done ? const Color(0xFF00583A) : Colors.grey.shade200)),
        ]),
        const SizedBox(width: 14),
        Expanded(child: Padding(padding: EdgeInsets.only(bottom: index < total - 1 ? 20 : 0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(step.title, style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.bold, color: step.done ? const Color(0xFF00583A) : Colors.grey.shade400)),
          const SizedBox(height: 2),
          Text(step.subtitle, style: GoogleFonts.outfit(fontSize: 11, color: step.done ? Colors.grey.shade700 : Colors.grey.shade400)),
        ]))),
      ]),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    Color color; IconData icon; String label;
    switch (status) {
      case 'in_progress': color = const Color(0xFF00A86B); icon = Icons.directions_bike; label = 'En cours de livraison'; break;
      case 'delivered': color = const Color(0xFF16C583); icon = Icons.check_circle; label = 'Livraison reçue ✓'; break;
      case 'non_recupere': color = const Color(0xFFE67E22); icon = Icons.hourglass_empty_rounded; label = 'Non récupérée'; break;
      default: color = Colors.orange.shade700; icon = Icons.hourglass_top; label = 'En attente de prise en charge';
    }
    return Container(
      width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(gradient: LinearGradient(colors: [color, color.withOpacity(0.8)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
          child: Icon(icon, color: Colors.white, size: 24)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Statut de livraison', style: GoogleFonts.outfit(color: Colors.white70, fontSize: 12)),
          Text(label, style: GoogleFonts.outfit(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        ])),
      ]),
    );
  }
}

class _TrackStep {
  const _TrackStep(this.title, this.subtitle, this.icon, this.status, this.done);
  final String title, subtitle, status; final IconData icon; final bool done;
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
    Text(label, style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade500)),
    Flexible(child: Text(value, style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade800), textAlign: TextAlign.end, overflow: TextOverflow.ellipsis)),
  ]);
}

class _LivreurActionSection extends StatefulWidget {
  const _LivreurActionSection({required this.docId, required this.data});
  final String docId;
  final Map<String, dynamic> data;

  @override
  State<_LivreurActionSection> createState() => _LivreurActionSectionState();
}

class _LivreurActionSectionState extends State<_LivreurActionSection> {
  bool _busy = false;
  late final Future<DocumentSnapshot> _livreurDocFuture;

  @override
  void initState() {
    super.initState();
    _livreurDocFuture = currentUserUid.isEmpty
        ? Future.value(null as dynamic)
        : FirebaseFirestore.instance.collection('livreurs').doc(currentUserUid).get();
  }

  Future<void> _confirmPickup() async {
    setState(() => _busy = true);
    try {
      await FirebaseFirestore.instance.collection('deliveries').doc(widget.docId).update({
        'livreur_id': currentUserUid,
        'status': 'in_progress',
        'delivery_status': 'in_progress',
        'accepted_at': FieldValue.serverTimestamp(),
      });
      final orderId = widget.data['order_id'] as String?;
      if (orderId != null && orderId.isNotEmpty) {
        await FirebaseFirestore.instance.collection('orders').doc(orderId).update({'delivery_status': 'in_progress'});
      }
      final prescriptionId = widget.data['prescription_id'] as String?;
      if (prescriptionId != null && prescriptionId.isNotEmpty) {
        await FirebaseFirestore.instance.collection('prescriptions').doc(prescriptionId).update({
          'delivery_status': 'in_progress',
          'updated_at': FieldValue.serverTimestamp(),
        });
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Livraison prise en charge — En cours !'), backgroundColor: Color(0xFF007560)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmDelivered() async {
    setState(() => _busy = true);
    try {
      await FirebaseFirestore.instance.collection('deliveries').doc(widget.docId).update({
        'status': 'delivered',
        'delivery_status': 'delivered',
        'delivered_at': FieldValue.serverTimestamp(),
      });
      final orderId = widget.data['order_id'] as String?;
      if (orderId != null && orderId.isNotEmpty) {
        await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
          'status': 'delivered',
          'delivery_status': 'delivered',
          'updated_at': FieldValue.serverTimestamp(),
        });
      }
      final prescriptionId = widget.data['prescription_id'] as String?;
      if (prescriptionId != null && prescriptionId.isNotEmpty) {
        await FirebaseFirestore.instance.collection('prescriptions').doc(prescriptionId).update({
          'status': 'delivered',
          'delivery_status': 'delivered',
          'delivered_at': FieldValue.serverTimestamp(),
          'updated_at': FieldValue.serverTimestamp(),
        });
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Livraison reçue confirmée ✓ !'), backgroundColor: Color(0xFF00A884)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmNotCollected() async {
    setState(() => _busy = true);
    try {
      await FirebaseFirestore.instance.collection('deliveries').doc(widget.docId).update({
        'status': 'non_recupere',
        'delivery_status': 'non_recupere',
        'updated_at': FieldValue.serverTimestamp(),
      });
      final orderId = widget.data['order_id'] as String?;
      if (orderId != null && orderId.isNotEmpty) {
        await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
          'status': 'non_recupere',
          'delivery_status': 'non_recupere',
          'updated_at': FieldValue.serverTimestamp(),
        });
      }
      final prescriptionId = widget.data['prescription_id'] as String?;
      if (prescriptionId != null && prescriptionId.isNotEmpty) {
        await FirebaseFirestore.instance.collection('prescriptions').doc(prescriptionId).update({
          'status': 'non_recupere',
          'delivery_status': 'non_recupere',
          'updated_at': FieldValue.serverTimestamp(),
        });
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Livraison marquée comme Non récupérée'), backgroundColor: Color(0xFFE67E22)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (currentUserUid.isEmpty) return const SizedBox.shrink();
    return FutureBuilder<DocumentSnapshot>(
      future: _livreurDocFuture,
      builder: (context, snap) {
        final isLivreur = (snap.hasData && snap.data?.exists == true) ||
            (widget.data['livreur_id'] != null && widget.data['livreur_id'] == currentUserUid);
        if (!isLivreur) return const SizedBox.shrink();

        final status = (widget.data['status'] as String?) ?? 'pending_pickup';
        if (status == 'pending_pickup') {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _busy ? null : _confirmPickup,
                icon: const Icon(Icons.check_rounded, size: 18),
                label: Text(
                  'J\'ai reçu la livraison',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF007560),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          );
        }
        if (status == 'in_progress') {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _busy ? null : _confirmDelivered,
                    icon: const Icon(Icons.done_all_rounded, size: 18),
                    label: Text(
                      'Livraison reçue ✓',
                      style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00A884),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _confirmNotCollected,
                    icon: const Icon(Icons.hourglass_empty_rounded, size: 18),
                    label: Text(
                      'Client absent / Non récupérée',
                      style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFE67E22),
                      side: const BorderSide(color: Color(0xFFE67E22)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}
