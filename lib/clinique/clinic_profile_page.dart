import 'package:cloud_firestore/cloud_firestore.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/components/header_waves_background.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/components/log_out_widget.dart';
import '/clinique/clinic_beds_page.dart';
import '/clinique/clinic_team_page.dart';
import '/clinique/clinic_blood_bank_page.dart';

class ClinicProfilePage extends StatefulWidget {
  const ClinicProfilePage({super.key});

  @override
  State<ClinicProfilePage> createState() => _ClinicProfilePageState();
}

class _ClinicProfilePageState extends State<ClinicProfilePage> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _horairesCtrl = TextEditingController();
  String _establishmentType = 'clinique';
  bool _isOpen = true;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Widget _buildProfileShortcut({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFDCEEE6)),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.bold, color: const Color(0xFF0F2D1F))),
                  Text(subtitle, style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF007560)),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _horairesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final uid = currentUserUid;
    if (uid.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final d = doc.data() ?? {};
      _nameCtrl.text = ((d['display_name'] ?? d['displayName'] ?? currentUserDisplayName) as String).trim();
      _phoneCtrl.text = ((d['phone_number'] ?? d['phone'] ?? '') as String).trim();
      _addressCtrl.text = ((d['address'] ?? d['location'] ?? '') as String).trim();
      _cityCtrl.text = ((d['city'] ?? d['ville'] ?? 'Brazzaville') as String).trim();
      _horairesCtrl.text = ((d['horaires'] ?? d['bio'] ?? '') as String).trim();
      _establishmentType = ((d['establishment_type'] ?? 'clinique') as String).toLowerCase();
      _isOpen = (d['is_open'] as bool?) ?? true;
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _saveProfile() async {
    final uid = currentUserUid;
    if (uid.isEmpty) return;
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'display_name': _nameCtrl.text.trim(),
        'phone_number': _phoneCtrl.text.trim(),
        'address': _addressCtrl.text.trim(),
        'city': _cityCtrl.text.trim(),
        'horaires': _horairesCtrl.text.trim(),
        'establishment_type': _establishmentType,
        'is_open': _isOpen,
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Profil établissement enregistré ✓'),
          backgroundColor: Color(0xFF00A884),
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Erreur : $e'),
          backgroundColor: Colors.red.shade700,
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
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
        title: Text3D(child: Text('Profil Établissement', style: GoogleFonts.outfit(fontWeight: FontWeight.bold))),
        actions: [
          IconButton3D(
            tooltip: 'Déconnexion',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              await showModalBottomSheet3D(
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                enableDrag: false,
                context: context,
                builder: (context) => Padding(
                  padding: MediaQuery.viewInsetsOf(context),
                  child: const LogOutWidget(),
                ),
              );
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF007560)))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ─── RACCOURCIS : LITS, ÉQUIPE & BANQUE DE SANG ───
                  _buildProfileShortcut(
                    icon: Icons.bed_rounded,
                    iconColor: const Color(0xFF007560),
                    title: 'Gestion des Lits',
                    subtitle: 'Suivre l\'occupation et l\'état des lits',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ClinicBedsPage())),
                  ),
                  const SizedBox(height: 10),
                  _buildProfileShortcut(
                    icon: Icons.people_alt_rounded,
                    iconColor: const Color(0xFFF59E0B),
                    title: 'Équipe du Personnel',
                    subtitle: 'Gérer les collaborateurs et leurs accès',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ClinicTeamPage())),
                  ),
                  const SizedBox(height: 10),
                  _buildProfileShortcut(
                    icon: Icons.bloodtype_rounded,
                    iconColor: const Color(0xFFDC2626),
                    title: 'Banque de Sang',
                    subtitle: 'Stocks par groupe sanguin et demandes',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ClinicBloodBankPage())),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFDCEEE6)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: const Color(0xFF007560).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.local_hospital_rounded, color: Color(0xFF007560), size: 30),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _nameCtrl.text.isNotEmpty ? _nameCtrl.text : 'Mon Établissement',
                                style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              Text(
                                currentUserEmail,
                                style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFDCEEE6)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          activeThumbColor: const Color(0xFF00A884),
                          title: Text('Établissement ouvert', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14)),
                          subtitle: Text(_isOpen ? 'Visible comme ouvert aux patients' : 'Affiché comme fermé',
                              style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600)),
                          value: _isOpen,
                          onChanged: (v) => setState(() => _isOpen = v),
                        ),
                        const Divider(),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: ['clinique', 'hopital', 'laboratoire'].contains(_establishmentType)
                              ? _establishmentType
                              : 'clinique',
                          decoration: InputDecoration(
                            labelText: 'Type d\'établissement',
                            prefixIcon: const Icon(Icons.apartment_rounded),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'clinique', child: Text('Clinique / Polyclinique')),
                            DropdownMenuItem(value: 'hopital', child: Text('Hôpital / CHU')),
                            DropdownMenuItem(value: 'laboratoire', child: Text('Laboratoire d\'analyses')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _establishmentType = v);
                          },
                        ),
                        const SizedBox(height: 12),
                        Field3D(child: TextField(
                          controller: _nameCtrl,
                          decoration: InputDecoration(
                            labelText: 'Nom de l\'établissement',
                            prefixIcon: const Icon(Icons.badge_outlined),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        )),
                        const SizedBox(height: 12),
                        Field3D(child: TextField(
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText: 'Téléphone d\'accueil',
                            prefixIcon: const Icon(Icons.phone_outlined),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        )),
                        const SizedBox(height: 12),
                        Field3D(child: TextField(
                          controller: _cityCtrl,
                          decoration: InputDecoration(
                            labelText: 'Ville',
                            prefixIcon: const Icon(Icons.location_city_outlined),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        )),
                        const SizedBox(height: 12),
                        Field3D(child: TextField(
                          controller: _addressCtrl,
                          decoration: InputDecoration(
                            labelText: 'Adresse / Quartier',
                            prefixIcon: const Icon(Icons.location_on_outlined),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        )),
                        const SizedBox(height: 12),
                        Field3D(child: TextField(
                          controller: _horairesCtrl,
                          maxLines: 2,
                          decoration: InputDecoration(
                            labelText: 'Horaires & présentation',
                            hintText: 'Ex : Ouvert 24h/24 · Urgences & consultations',
                            prefixIcon: const Icon(Icons.schedule_outlined),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        )),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton3D.icon(
                    onPressed: _saving ? null : _saveProfile,
                    icon: _saving
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.save_outlined, color: Colors.white),
                    label: Text(
                      _saving ? 'Enregistrement...' : 'Enregistrer le profil',
                      style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF007560),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
