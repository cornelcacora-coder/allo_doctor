import 'package:cloud_firestore/cloud_firestore.dart';
import '/flutter_flow/anim3d.dart';
import '/flutter_flow/buttons3d.dart';
import '/components/header_waves_background.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/livreur/home_livreur/home_livreur_widget.dart';
import '/backend/pharmacy_delivery_service.dart';
import '/components/signature_pad_dialog.dart';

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
        backgroundColor: Colors.transparent,
          flexibleSpace: const HeaderWavesBackground(),
        elevation: 0,
        leading: IconButton3D(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => context.safePop(),
        ),
        title: Text3D(child: Text('Suivi de Livraison', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17))),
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
                            ElevatedButton3D.icon(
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
        if (data['patient_uid'] == currentUserUid && status != 'delivered' && status != 'non_recupere') ...[
          _DeliveryCodeCard(deliveryId: docId),
          const SizedBox(height: 16),
        ],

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
            Text('Etapes de livraison', style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.bold, color: const Color(0xFF007560))),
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
          const Icon(Icons.receipt_long_outlined, color: Color(0xFF007560), size: 18),
          const SizedBox(width: 8),
          Text('Commande', style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.bold, color: const Color(0xFF007560))),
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
                const Icon(Icons.verified_rounded, color: Color(0xFF007560), size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Réceptionné & signé par : ${data['signed_by'] ?? 'Client'}',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF007560),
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
          child: const Icon(Icons.delivery_dining, color: Color(0xFF007560), size: 26)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Votre livreur', style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade500)),
          Text(data['livreur_name'] ?? 'Livreur', style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.bold, color: const Color(0xFF1A1A2E))),
          if ((data['livreur_phone'] as String? ?? '').isNotEmpty)
            Text(data['livreur_phone'], style: GoogleFonts.outfit(fontSize: 12, color: const Color(0xFF007560))),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(color: const Color(0xFFE8F7F2), borderRadius: BorderRadius.circular(20)),
          child: Row(children: [
            const Icon(Icons.star_rounded, color: Color(0xFFFFC107), size: 14),
            const SizedBox(width: 4),
            Text('Livreur', style: GoogleFonts.outfit(fontSize: 11, color: const Color(0xFF007560), fontWeight: FontWeight.w600)),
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
              color: step.done ? const Color(0xFF007560) : Colors.grey.shade200,
              shape: BoxShape.circle,
            ),
            child: Icon(step.icon, color: step.done ? Colors.white : Colors.grey.shade400, size: 18),
          ),
          if (index < total - 1) Expanded(child: Container(width: 2, color: step.done ? const Color(0xFF007560) : Colors.grey.shade200)),
        ]),
        const SizedBox(width: 14),
        Expanded(child: Padding(padding: EdgeInsets.only(bottom: index < total - 1 ? 20 : 0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(step.title, style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.bold, color: step.done ? const Color(0xFF007560) : Colors.grey.shade400)),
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
      case 'in_progress': color = const Color(0xFF00A884); icon = Icons.directions_bike; label = 'En cours de livraison'; break;
      case 'delivered': color = const Color(0xFF00A884); icon = Icons.check_circle; label = 'Livraison reçue ✓'; break;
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

  /// Étape signée par le livreur : prise en charge, en route, remise.
  Future<void> _signStep(DeliveryStep step) async {
    String? code;
    int attemptsUsed = 0;
    if (step == DeliveryStep.delivered) {
      // 5 essais au maximum : chaque essai est compté AVANT d'être vérifié.
      final ref = FirebaseFirestore.instance.collection('deliveries').doc(widget.docId);
      final fresh = (await ref.get()).data() ?? {};
      final used = (fresh['code_attempts'] as num?)?.toInt() ?? 0;
      if (used >= kMaxCodeAttempts) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Livraison bloquée après 5 codes incorrects. La pharmacie doit la débloquer.'),
            backgroundColor: Colors.red));
        }
        return;
      }
      code = await _askDeliveryCode();
      if (code == null || !mounted) return;
      attemptsUsed = used + 1;
      await ref.update({'code_attempts': attemptsUsed, 'updated_at': FieldValue.serverTimestamp()});
      if (!mounted) return;
    }
    final sig = await showSignaturePad(
      context,
      title: step.label,
      subtitle: step == DeliveryStep.delivered
          ? 'Faites signer la remise et indiquez qui reçoit la commande.'
          : 'Votre signature confirme cette étape de la livraison.',
      askReceiverName: step == DeliveryStep.delivered,
    );
    if (sig == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await signDeliveryStep(
        deliveryId: widget.docId,
        delivery: widget.data,
        step: step,
        signaturePng: sig.pngDataUri,
        receivedBy: sig.receivedBy,
        code: code,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${step.label} — signé ✓'), backgroundColor: const Color(0xFF007560)),
        );
      }
    } catch (e) {
      if (step == DeliveryStep.delivered && attemptsUsed >= kMaxCodeAttempts) {
        await notifyDeliveryBlocked(widget.docId, widget.data);
      }
      if (mounted) {
        final denied = e.toString().contains('permission-denied');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(denied && step == DeliveryStep.delivered
              ? (kMaxCodeAttempts - attemptsUsed > 0
                  ? 'Code incorrect — C:/Users/PC/AppData/Local/Temp/claude/8f7776f36a30b93d/a75b9faa-46a4-4d50-bc01-57dc89ab85a4/scratchpad/dt.pl essai(s) restant(s).'
                  : 'Code incorrect — livraison bloquée. La pharmacie a été prévenue.')
              : denied
                  ? 'Action non autorisée.'
                  : 'Erreur: '),
          backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Motif obligatoire et tentative de contact avant de déclarer « non récupérée ».
  Future<String?> _askNotCollectedReason() async {
    const reasons = ['Patient absent', 'Patient injoignable', 'Refus du patient', 'Adresse introuvable'];
    String? selected;
    bool called = false;
    return showDialog3D<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Livraison non récupérée'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            ...reasons.map((r) => RadioListTile<String>(
                  contentPadding: EdgeInsets.zero,
                  value: r,
                  groupValue: selected,
                  title: Text(r),
                  onChanged: (v) => setDlg(() => selected = v),
                )),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: called,
              title: const Text('J\'ai tenté de joindre le patient par téléphone'),
              onChanged: (v) => setDlg(() => called = v == true),
            ),
            const Text('La commande doit être rapportée à la pharmacie, qui confirmera son retour.',
                style: TextStyle(fontSize: 12)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
            ElevatedButton(
              onPressed: (selected != null && called) ? () => Navigator.pop(ctx, selected) : null,
              child: const Text('Confirmer'),
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> _askDeliveryCode() async {
    final ctrl = TextEditingController();
    final res = await showDialog3D<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text3D(child: Text('Code de remise', style: GoogleFonts.outfit(fontWeight: FontWeight.bold))),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Demandez au patient le code à 4 chiffres affiché dans son suivi de livraison.',
              style: GoogleFonts.outfit(fontSize: 13)),
          const SizedBox(height: 12),
          Field3D(child: TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            maxLength: 4,
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(fontSize: 24, letterSpacing: 8, fontWeight: FontWeight.bold),
            decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
          )),
        ]),
        actions: [
          TextButton3D(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          ElevatedButton3D(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF007560), foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Valider'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    return (res == null || res.isEmpty) ? null : res;
  }

  Future<void> _confirmPickup() => _signStep(DeliveryStep.pickup);
  Future<void> _confirmDelivered() => _signStep(DeliveryStep.delivered);

  Future<void> _confirmNotCollected() async {
    final reason = await _askNotCollectedReason();
    if (reason == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await markDeliveryNotCollected(widget.docId, widget.data, reason: reason);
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
              child: ElevatedButton3D.icon(
                onPressed: _busy ? null : _confirmPickup,
                icon: const Icon(Icons.draw_outlined, size: 18),
                label: Text(
                  'Signer la prise en charge',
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
          final sigs = widget.data['signatures'] as Map? ?? const {};
          final inTransitSigned = sigs['in_transit'] != null;
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton3D.icon(
                    onPressed: _busy
                        ? null
                        : (inTransitSigned ? _confirmDelivered : () => _signStep(DeliveryStep.inTransit)),
                    icon: Icon(inTransitSigned ? Icons.done_all_rounded : Icons.draw_outlined, size: 18),
                    label: Text(
                      inTransitSigned ? 'Signer la remise au patient' : 'Signer : en route',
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
                  child: OutlinedButton3D.icon(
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

/// Code de remise montré au patient : il le donne au livreur à la réception.
class _DeliveryCodeCard extends StatelessWidget {
  const _DeliveryCodeCard({required this.deliveryId});
  final String deliveryId;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('delivery_codes').doc(deliveryId).snapshots(),
      builder: (context, snap) {
        final code = snap.data?.data()?['code']?.toString();
        if (code == null) return const SizedBox.shrink();
        return Card3D(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF0F8A7E), Color(0xFF139687)]),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(children: [
              Text('Votre code de remise', style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 6),
              Text(code, style: GoogleFonts.outfit(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: 10)),
              const SizedBox(height: 6),
              Text('Donnez ce code au livreur uniquement quand vous avez reçu votre commande.',
                  textAlign: TextAlign.center, style: GoogleFonts.outfit(color: Colors.white, fontSize: 12)),
            ]),
          ),
        );
      },
    );
  }
}
