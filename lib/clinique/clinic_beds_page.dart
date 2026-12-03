import 'package:cloud_firestore/cloud_firestore.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/components/header_waves_background.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '/auth/firebase_auth/auth_util.dart';

class ClinicBedsPage extends StatefulWidget {
  const ClinicBedsPage({super.key, this.clinicIdOverride});

  final String? clinicIdOverride;

  @override
  State<ClinicBedsPage> createState() => _ClinicBedsPageState();
}

class _ClinicBedsPageState extends State<ClinicBedsPage> {
  String get _clinicId =>
      (widget.clinicIdOverride != null && widget.clinicIdOverride!.isNotEmpty)
          ? widget.clinicIdOverride!
          : currentUserUid;

  String _selectedServiceFilter = 'Tous';

  Future<void> _showAddBedDialog() async {
    final labelCtrl = TextEditingController();
    final svcSnap = await FirebaseFirestore.instance
        .collection('clinics')
        .doc(_clinicId)
        .collection('services')
        .orderBy('name')
        .get();
    final services = svcSnap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
    if (!mounted) return;

    String? selectedSvcId = services.isNotEmpty ? services.first['id'] as String? : null;
    String selectedSvcName = services.isNotEmpty ? ((services.first['name'] as String?) ?? 'Service') : 'Hospitalisation';

    await showDialog3D(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text3D(child: Text('Ajouter un lit / chambre', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16))),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Field3D(child: TextField(
                controller: labelCtrl,
                decoration: InputDecoration(
                  labelText: 'Nom du lit / chambre *',
                  hintText: 'Ex : Chambre 3 - Lit A',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              )),
              const SizedBox(height: 12),
              if (services.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: selectedSvcId,
                  decoration: InputDecoration(
                    labelText: 'Service *',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  items: services
                      .map((s) => DropdownMenuItem<String>(
                            value: s['id'] as String?,
                            child: Text((s['name'] as String?) ?? '', style: GoogleFonts.outfit(fontSize: 13.5)),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      final svc = services.firstWhere((s) => s['id'] == v);
                      setDlg(() {
                        selectedSvcId = v;
                        selectedSvcName = (svc['name'] as String?) ?? '';
                      });
                    }
                  },
                ),
            ],
          ),
          actions: [
            TextButton3D(onPressed: () => Navigator.pop(ctx), child: Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey))),
            ElevatedButton3D(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF007560)),
              onPressed: () async {
                final label = labelCtrl.text.trim();
                if (label.isEmpty) return;
                await FirebaseFirestore.instance.collection('clinics').doc(_clinicId).collection('beds').add({
                  'label': label,
                  'service_id': selectedSvcId ?? '',
                  'service_name': selectedSvcName,
                  'status': 'libre', // 'libre' | 'occupe' | 'nettoyage'
                  'patient_name': '',
                  'episode_id': '',
                  'created_at': FieldValue.serverTimestamp(),
                });
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text('Ajouter', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAssignPatientDialog(String bedId, String bedLabel) async {
    final epSnap = await FirebaseFirestore.instance
        .collection('care_episodes')
        .where('clinic_id', isEqualTo: _clinicId)
        .where('status', isEqualTo: 'active')
        .get();
    final episodes = epSnap.docs;
    if (!mounted) return;

    if (episodes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucun patient actif à affecter pour le moment.')),
      );
      return;
    }

    await showDialog3D(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text3D(child: Text('Affecter $bedLabel', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16))),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView3D.separated(
            shrinkWrap: true,
            itemCount: episodes.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final ep = episodes[i];
              final d = ep.data();
              final pName = (d['patient_name'] as String?) ?? 'Patient';
              final svc = (d['current_service_name'] as String?) ?? '';
              return ListTile(
                title: Text(pName, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13.5)),
                subtitle: Text(svc, style: GoogleFonts.outfit(fontSize: 11.5, color: Colors.grey.shade600)),
                trailing: const Icon(Icons.bed_outlined, color: Color(0xFF007560)),
                onTap: () async {
                  await FirebaseFirestore.instance.collection('clinics').doc(_clinicId).collection('beds').doc(bedId).update({
                    'status': 'occupe',
                    'patient_name': pName,
                    'episode_id': ep.id,
                    'updated_at': FieldValue.serverTimestamp(),
                  });
                  await FirebaseFirestore.instance.collection('care_episodes').doc(ep.id).update({
                    'bed': bedLabel,
                    'updated_at': FieldValue.serverTimestamp(),
                  });
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton3D(onPressed: () => Navigator.pop(ctx), child: Text('Fermer', style: GoogleFonts.outfit(color: Colors.grey))),
        ],
      ),
    );
  }

  Future<void> _setBedStatus(String bedId, String status, {String episodeId = ''}) async {
    await FirebaseFirestore.instance.collection('clinics').doc(_clinicId).collection('beds').doc(bedId).update({
      'status': status,
      if (status != 'occupe') 'patient_name': '',
      if (status != 'occupe') 'episode_id': '',
      'updated_at': FieldValue.serverTimestamp(),
    });
    if (status != 'occupe' && episodeId.isNotEmpty) {
      await FirebaseFirestore.instance.collection('care_episodes').doc(episodeId).update({
        'bed': '',
        'updated_at': FieldValue.serverTimestamp(),
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
          flexibleSpace: const HeaderWavesBackground(),
        foregroundColor: Colors.white,
        title: Text3D(child: Text('Gestion des lits & Chambres', style: GoogleFonts.outfit(fontWeight: FontWeight.bold))),
        actions: [
          TextButton3D.icon(
            onPressed: _showAddBedDialog,
            icon: const Icon(Icons.add_rounded, color: Colors.white, size: 20),
            label: Text('Lit', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: _clinicId.isEmpty
          ? const SizedBox.shrink()
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance.collection('clinics').doc(_clinicId).collection('beds').snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Color(0xFF007560)));
                }
                final docs = snap.data?.docs ?? [];
                final libreCount = docs.where((d) => (d.data()['status'] ?? 'libre') == 'libre').length;
                final occupeCount = docs.where((d) => d.data()['status'] == 'occupe').length;
                final cleanCount = docs.where((d) => d.data()['status'] == 'nettoyage').length;

                final services = <String>{'Tous', ...docs.map((d) => (d.data()['service_name'] as String?) ?? '').where((s) => s.isNotEmpty)};
                final filtered = _selectedServiceFilter == 'Tous'
                    ? docs
                    : docs.where((d) => d.data()['service_name'] == _selectedServiceFilter).toList();

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                      child: Row(
                        children: [
                          _statBox('Libres', '$libreCount', const Color(0xFF00A884), const Color(0xFFEAF8F1)),
                          const SizedBox(width: 8),
                          _statBox('Occupés', '$occupeCount', const Color(0xFF007560), const Color(0xFFEBF5FF)),
                          const SizedBox(width: 8),
                          _statBox('Nettoyage', '$cleanCount', const Color(0xFFD97706), const Color(0xFFFEF3C7)),
                        ],
                      ),
                    ),
                    if (services.length > 1)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        child: Row(
                          children: services.map((s) {
                            final selected = _selectedServiceFilter == s;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(s, style: GoogleFonts.outfit(fontSize: 12, color: selected ? Colors.white : Colors.black87)),
                                selected: selected,
                                selectedColor: const Color(0xFF007560),
                                onSelected: (_) => setState(() => _selectedServiceFilter = s),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    Expanded(
                      child: filtered.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.bed_outlined, size: 54, color: Colors.grey.shade400),
                                    const SizedBox(height: 12),
                                    Text('Aucun lit enregistré.', style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 4),
                                    Text('Appuyez sur "+ Lit" en haut à droite pour ajouter vos chambres et lits.',
                                        textAlign: TextAlign.center, style: GoogleFonts.outfit(fontSize: 12.5, color: Colors.grey.shade600)),
                                  ],
                                ),
                              ),
                            )
                          : ListView3D.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (_, i) {
                                final doc = filtered[i];
                                final d = doc.data();
                                final label = (d['label'] as String?) ?? 'Lit';
                                final svc = (d['service_name'] as String?) ?? '';
                                final status = (d['status'] as String?) ?? 'libre';
                                final pName = (d['patient_name'] as String?) ?? '';
                                final epId = (d['episode_id'] as String?) ?? '';

                                final Color badgeColor = status == 'occupe'
                                    ? const Color(0xFF007560)
                                    : (status == 'nettoyage' ? const Color(0xFFD97706) : const Color(0xFF00A884));
                                final String badgeText = status == 'occupe'
                                    ? 'Occupé'
                                    : (status == 'nettoyage' ? 'Nettoyage' : 'Libre');

                                return Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: badgeColor.withValues(alpha: 0.35)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(Icons.bed_rounded, color: badgeColor, size: 22),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(label, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14.5)),
                                                if (svc.isNotEmpty)
                                                  Text(svc, style: GoogleFonts.outfit(fontSize: 11.5, color: Colors.grey.shade600)),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(color: badgeColor, borderRadius: BorderRadius.circular(20)),
                                            child: Text(badgeText, style: GoogleFonts.outfit(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                                          ),
                                        ],
                                      ),
                                      if (status == 'occupe' && pName.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 8),
                                          child: Text('Patient : $pName', style: GoogleFonts.outfit(fontSize: 12.5, fontWeight: FontWeight.w600)),
                                        ),
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          if (status == 'libre') ...[
                                            Expanded(
                                              child: ElevatedButton3D(
                                                onPressed: () => _showAssignPatientDialog(doc.id, label),
                                                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF007560)),
                                                child: Text('Affecter patient', style: GoogleFonts.outfit(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            OutlinedButton3D(
                                              onPressed: () => _setBedStatus(doc.id, 'nettoyage'),
                                              child: Text('Nettoyage', style: GoogleFonts.outfit(fontSize: 12)),
                                            ),
                                          ] else if (status == 'occupe') ...[
                                            Expanded(
                                              child: OutlinedButton3D(
                                                onPressed: () => _setBedStatus(doc.id, 'nettoyage', episodeId: epId),
                                                style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFD97706)),
                                                child: Text('Libérer (→ Nettoyage)', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold)),
                                              ),
                                            ),
                                          ] else ...[
                                            Expanded(
                                              child: ElevatedButton3D(
                                                onPressed: () => _setBedStatus(doc.id, 'libre'),
                                                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00A884)),
                                                child: Text('Marquer prêt (Libre)', style: GoogleFonts.outfit(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                                              ),
                                            ),
                                          ],
                                          IconButton3D(
                                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                            onPressed: () => FirebaseFirestore.instance.collection('clinics').doc(_clinicId).collection('beds').doc(doc.id).delete(),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _statBox(String label, String value, Color color, Color bg) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Column(
          children: [
            Text(value, style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
            Text(label, style: GoogleFonts.outfit(fontSize: 11.5, color: color, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
