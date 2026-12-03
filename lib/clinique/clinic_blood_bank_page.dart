import 'package:cloud_firestore/cloud_firestore.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/components/header_waves_background.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '/auth/firebase_auth/auth_util.dart';
import '/flutter_flow/flutter_flow_theme.dart';

/// Page de gestion de la Banque de Sang côté Clinique.
/// Permet de :
/// - Publier/masquer la banque de sang de la clinique dans `blood_banks/{clinicId}`
/// - Gérer le stock de poches par groupe sanguin (A+, A-, B+, B-, O+, O-, AB+, AB-)
/// - Traiter les demandes de poches de sang (`blood_requests`)
class ClinicBloodBankPage extends StatefulWidget {
  const ClinicBloodBankPage({super.key});

  @override
  State<ClinicBloodBankPage> createState() => _ClinicBloodBankPageState();
}

class _ClinicBloodBankPageState extends State<ClinicBloodBankPage>
    with SingleTickerProviderStateMixin {
  static const Color _teal = Color(0xFF007560);
  static const Color _bloodRed = Color(0xFFCC0F0F);
  static const List<String> _bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'O+',
    'O-',
    'AB+',
    'AB-',
  ];

  late final TabController _tabController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<Map<String, String>> _fetchClinicInfo(String uid) async {
    String name = currentUserDisplayName.trim();
    String address = '';
    String city = 'Brazzaville';
    String phone = '';
    String photoUrl = '';
    try {
      final results = await Future.wait([
        FirebaseFirestore.instance.collection('users').doc(uid).get(),
        FirebaseFirestore.instance.collection('practitioners').doc(uid).get(),
      ]);
      final u = results[0].data() ?? {};
      final p = results[1].data() ?? {};
      final rawName = (p['name'] ?? u['display_name'] ?? u['displayName'] ?? u['name'] ?? name)
          .toString()
          .trim();
      if (rawName.isNotEmpty) name = rawName;
      address = (p['address'] ?? u['address'] ?? '').toString().trim();
      final c = (p['city'] ?? u['city'] ?? '').toString().trim();
      if (c.isNotEmpty) city = c;
      phone = (p['phone_number'] ?? u['phone_number'] ?? '').toString().trim();
      photoUrl = (p['photo_url'] ?? u['photo_url'] ?? '').toString().trim();
    } catch (_) {}
    return {
      'name': name.isNotEmpty ? name : 'Banque de Sang',
      'address': address.isNotEmpty ? address : city,
      'city': city,
      'phone': phone,
      'photo_url': photoUrl,
    };
  }

  Future<void> _updateBloodStock({
    required Map<String, int> newStock,
    required bool isOpen,
  }) async {
    final uid = currentUserUid;
    if (uid.isEmpty) return;

    setState(() => _saving = true);
    try {
      final info = await _fetchClinicInfo(uid);
      final availableGroups = _bloodGroups
          .where((g) => (newStock[g] ?? 0) > 0)
          .toList();

      await FirebaseFirestore.instance.collection('blood_banks').doc(uid).set({
        'clinic_id': uid,
        'uid': uid,
        'name': info['name'],
        'location': info['address'],
        'address': info['address'],
        'city': info['city'],
        'phone': info['phone'],
        'photo_url': info['photo_url'],
        'status': isOpen ? 'actif' : 'inactif',
        'is_open': isOpen,
        'groups': availableGroups,
        'blood_groups': availableGroups,
        'stock': newStock,
        'inventory': newStock,
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la mise à jour : $e'),
            backgroundColor: _bloodRed,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _editStockDialog(
    BuildContext context,
    String group,
    int currentQty,
    Map<String, int> allStock,
    bool isOpen,
  ) async {
    final ctrl = TextEditingController(text: '$currentQty');
    final result = await showDialog3D<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _bloodRed.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                group,
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.bold,
                  color: _bloodRed,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Stock de poches',
                style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Field3D(child: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Nombre de poches disponibles',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        )),
        actions: [
          TextButton3D(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey)),
          ),
          ElevatedButton3D(
            style: ElevatedButton.styleFrom(
              backgroundColor: _teal,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              final val = int.tryParse(ctrl.text.trim());
              if (val == null || val < 0) return;
              Navigator.pop(ctx, val);
            },
            child: Text('Enregistrer', style: GoogleFonts.outfit(color: Colors.white)),
          ),
        ],
      ),
    );
    Future.delayed(const Duration(seconds: 1), ctrl.dispose); // après la fermeture

    if (result != null) {
      final updated = Map<String, int>.from(allStock);
      updated[group] = result;
      await _updateBloodStock(newStock: updated, isOpen: isOpen);
    }
  }

  Future<void> _updateRequestStatus({
    required String requestId,
    required String newStatus,
    required String group,
    required int quantity,
    required Map<String, int> currentStock,
    required bool isOpen,
  }) async {
    try {
      await FirebaseFirestore.instance
          .collection('blood_requests')
          .doc(requestId)
          .update({
        'status': newStatus,
        'updated_at': FieldValue.serverTimestamp(),
      });

      // Décrémenter le stock lors de la livraison
      if (newStatus == 'delivered' && group.isNotEmpty) {
        final updated = Map<String, int>.from(currentStock);
        final prev = updated[group] ?? 0;
        updated[group] = (prev - quantity).clamp(0, 9999);
        await _updateBloodStock(newStock: updated, isOpen: isOpen);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Statut mis à jour ✓'),
            backgroundColor: _teal,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e'), backgroundColor: _bloodRed),
        );
      }
    }
  }

  Map<String, int> _parseStock(Map<String, dynamic>? data) {
    final result = {for (final g in _bloodGroups) g: 0};
    if (data == null) return result;
    final raw = data['stock'] ?? data['inventory'];
    if (raw is Map) {
      for (final g in _bloodGroups) {
        final v = raw[g];
        if (v is num) {
          result[g] = v.toInt();
        } else if (v != null) {
          result[g] = int.tryParse(v.toString()) ?? 0;
        }
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final uid = currentUserUid;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
          flexibleSpace: const HeaderWavesBackground(),
        foregroundColor: Colors.white,
        elevation: 2,
        centerTitle: true,
        title: Text3D(child: Text(
          'Banque de Sang',
          style: GoogleFonts.outfit(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        )),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13),
          tabs: const [
            Tab(icon: Icon(Icons.bloodtype_rounded, size: 18), text: 'Stocks par groupe'),
            Tab(icon: Icon(Icons.list_alt_rounded, size: 18), text: 'Demandes patients'),
          ],
        ),
      ),
      body: uid.isEmpty
          ? const Center(child: Text('Non connecté'))
          : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('blood_banks')
                  .doc(uid)
                  .snapshots(),
              builder: (context, bankSnap) {
                final bankData = bankSnap.data?.data();
                final isOpen = (bankData?['is_open'] as bool?) ??
                    ((bankData?['status'] as String?) == 'actif');
                final stock = _parseStock(bankData);
                final totalPouches = stock.values.fold<int>(0, (a, b) => a + b);

                return TabBarView(
                  controller: _tabController,
                  children: [
                    // ── ONGLET 1 : STOCKS PAR GROUPE SANGUIN ──
                    SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Carte activation & résumé
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF8B0000), _bloodRed],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: _bloodRed.withOpacity(0.24),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.bloodtype_rounded,
                                        color: Colors.white, size: 22),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Visibilité côté patient',
                                        style: GoogleFonts.outfit(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    Switch(
                                      value: isOpen,
                                      activeColor: Colors.white,
                                      activeTrackColor: const Color(0xFF00A884),
                                      onChanged: _saving
                                          ? null
                                          : (val) => _updateBloodStock(
                                                newStock: stock,
                                                isOpen: val,
                                              ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  isOpen
                                      ? 'Votre clinique est visible dans la liste des Banques de Sang.'
                                      : 'Activez pour rendre votre stock visible aux patients.',
                                  style: GoogleFonts.outfit(
                                    color: Colors.white.withOpacity(0.9),
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    _summaryPill('Total poches', '$totalPouches'),
                                    const SizedBox(width: 10),
                                    _summaryPill(
                                      'Groupes dispo',
                                      '${stock.values.where((v) => v > 0).length}/8',
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          Text(
                            'STOCK PAR GROUPE SANGUIN',
                            style: GoogleFonts.outfit(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.6,
                              color: FlutterFlowTheme.of(context).secondaryText,
                            ),
                          ),
                          const SizedBox(height: 10),

                          GridView3D.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _bloodGroups.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                              childAspectRatio: 1.25,
                            ),
                            itemBuilder: (context, idx) {
                              final group = _bloodGroups[idx];
                              final qty = stock[group] ?? 0;
                              final isLow = qty > 0 && qty <= 3;
                              final isEmpty = qty == 0;
                              final badgeColor = isEmpty
                                  ? Colors.grey
                                  : isLow
                                      ? Colors.orange
                                      : const Color(0xFF00A884);
                              final badgeText = isEmpty
                                  ? 'Rupture'
                                  : isLow
                                      ? 'Faible'
                                      : 'Disponible';

                              return InkWell(
                                onTap: () => _editStockDialog(
                                    context, group, qty, stock, isOpen),
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: isEmpty
                                          ? FlutterFlowTheme.of(context).alternate
                                          : _bloodRed.withOpacity(0.25),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.03),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 9, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: _bloodRed.withOpacity(0.1),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              group,
                                              style: GoogleFonts.outfit(
                                                fontSize: 15,
                                                fontWeight: FontWeight.bold,
                                                color: _bloodRed,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 7, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: badgeColor.withOpacity(0.12),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              badgeText,
                                              style: GoogleFonts.outfit(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                                color: badgeColor,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          IconButton3D(
                                            visualDensity: VisualDensity.compact,
                                            onPressed: _saving || qty <= 0
                                                ? null
                                                : () {
                                                    final updated =
                                                        Map<String, int>.from(
                                                            stock);
                                                    updated[group] = qty - 1;
                                                    _updateBloodStock(
                                                        newStock: updated,
                                                        isOpen: isOpen);
                                                  },
                                            icon: const Icon(
                                                Icons.remove_circle_outline,
                                                color: _bloodRed),
                                          ),
                                          Text(
                                            '$qty',
                                            style: GoogleFonts.outfit(
                                              fontSize: 22,
                                              fontWeight: FontWeight.bold,
                                              color: FlutterFlowTheme.of(context)
                                                  .primaryText,
                                            ),
                                          ),
                                          IconButton3D(
                                            visualDensity: VisualDensity.compact,
                                            onPressed: _saving
                                                ? null
                                                : () {
                                                    final updated =
                                                        Map<String, int>.from(
                                                            stock);
                                                    updated[group] = qty + 1;
                                                    _updateBloodStock(
                                                        newStock: updated,
                                                        isOpen: isOpen);
                                                  },
                                            icon: const Icon(
                                                Icons.add_circle_outline,
                                                color: _teal),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    // ── ONGLET 2 : DEMANDES DES PATIENTS ──
                    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance
                          .collection('blood_requests')
                          .where('clinic_id', isEqualTo: uid)
                          .snapshots(),
                      builder: (context, reqSnap) {
                        if (reqSnap.connectionState == ConnectionState.waiting) {
                          return const Center(
                              child: CircularProgressIndicator(color: _teal));
                        }
                        final docs = (reqSnap.data?.docs ?? []).toList()
                          ..sort((a, b) {
                            final ta = a.data()['created_at'] as Timestamp?;
                            final tb = b.data()['created_at'] as Timestamp?;
                            return (tb?.millisecondsSinceEpoch ?? 0)
                                .compareTo(ta?.millisecondsSinceEpoch ?? 0);
                          });

                        if (docs.isEmpty) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.bloodtype_outlined,
                                      size: 56, color: Colors.grey.shade400),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Aucune demande de sang reçue',
                                    style: GoogleFonts.outfit(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Les demandes envoyées par les patients apparaîtront ici.',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.outfit(
                                      fontSize: 13,
                                      color: FlutterFlowTheme.of(context)
                                          .secondaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        return ListView3D.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: docs.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, idx) {
                            final doc = docs[idx];
                            final d = doc.data();
                            final patientName =
                                (d['patient_name'] as String?) ?? 'Patient';
                            final phone = (d['patient_phone'] as String?) ?? '';
                            final group = (d['blood_group'] as String?) ?? '';
                            final qty = (d['quantity'] as num?)?.toInt() ?? 1;
                            final status =
                                (d['status'] as String?) ?? 'pending';

                            final statusLabel = status == 'approved'
                                ? 'Approuvée'
                                : status == 'delivered'
                                    ? 'Livrée'
                                    : status == 'rejected'
                                        ? 'Refusée'
                                        : 'En attente';
                            final statusColor = status == 'approved'
                                ? const Color(0xFF00A884)
                                : status == 'delivered'
                                    ? const Color(0xFF00A884)
                                    : status == 'rejected'
                                        ? Colors.red
                                        : Colors.orange;

                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                    color:
                                        FlutterFlowTheme.of(context).alternate),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: _bloodRed.withOpacity(0.1),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          group,
                                          style: GoogleFonts.outfit(
                                            fontWeight: FontWeight.bold,
                                            color: _bloodRed,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              patientName,
                                              style: GoogleFonts.outfit(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14.5,
                                              ),
                                            ),
                                            Text(
                                              '$qty poche(s)${phone.isNotEmpty ? " · $phone" : ""}',
                                              style: GoogleFonts.outfit(
                                                fontSize: 12,
                                                color:
                                                    FlutterFlowTheme.of(context)
                                                        .secondaryText,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: statusColor.withOpacity(0.12),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          statusLabel,
                                          style: GoogleFonts.outfit(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: statusColor,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (status == 'pending' ||
                                      status == 'approved') ...[
                                    const SizedBox(height: 10),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        if (status == 'pending') ...[
                                          TextButton3D(
                                            onPressed: () =>
                                                _updateRequestStatus(
                                              requestId: doc.id,
                                              newStatus: 'rejected',
                                              group: group,
                                              quantity: qty,
                                              currentStock: stock,
                                              isOpen: isOpen,
                                            ),
                                            child: Text('Refuser',
                                                style: GoogleFonts.outfit(
                                                    color: Colors.red)),
                                          ),
                                          const SizedBox(width: 6),
                                          ElevatedButton3D(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: _teal,
                                              shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(8)),
                                            ),
                                            onPressed: () =>
                                                _updateRequestStatus(
                                              requestId: doc.id,
                                              newStatus: 'approved',
                                              group: group,
                                              quantity: qty,
                                              currentStock: stock,
                                              isOpen: isOpen,
                                            ),
                                            child: Text('Approuver',
                                                style: GoogleFonts.outfit(
                                                    color: Colors.white)),
                                          ),
                                        ],
                                        if (status == 'approved')
                                          ElevatedButton3D.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  const Color(0xFF00A884),
                                              shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(8)),
                                            ),
                                            onPressed: () =>
                                                _updateRequestStatus(
                                              requestId: doc.id,
                                              newStatus: 'delivered',
                                              group: group,
                                              quantity: qty,
                                              currentStock: stock,
                                              isOpen: isOpen,
                                            ),
                                            icon: const Icon(Icons.check,
                                                size: 16, color: Colors.white),
                                            label: Text('Marquer livrée',
                                                style: GoogleFonts.outfit(
                                                    color: Colors.white)),
                                          ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _summaryPill(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: GoogleFonts.outfit(color: Colors.white70, fontSize: 12)),
            Text(value,
                style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
