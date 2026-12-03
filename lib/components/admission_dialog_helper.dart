import 'package:cloud_firestore/cloud_firestore.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/establishment_service.dart';

/// Boîte de dialogue universelle pour admettre un patient dans un établissement ou service.
/// Prend en charge deux cas d'usage distincts :
/// 1. Patient AVEC compte Allô Docteur (recherche par téléphone ou nom, récupération automatique du profil)
/// 2. Patient SANS compte Allô Docteur (admission directe / anonyme / urgence externe sans identifiant)
class AdmissionDialogHelper {
  static Future<void> show({
    required BuildContext context,
    required String clinicId,
    required String clinicName,
    String? defaultServiceId,
    String defaultServiceName = 'Urgences',
    bool isUrgenceDefault = true,
    VoidCallback? onAdmitted,
  }) async {
    final uid = clinicId.isNotEmpty ? clinicId : currentUserUid;
    final isUrgenceService = defaultServiceName.toLowerCase().contains('urgence') || isUrgenceDefault;

    // Récupérer la liste des services de l'établissement
    List<Map<String, dynamic>> services = [];
    String selectedServiceId = defaultServiceId ?? '';
    String selectedServiceName = defaultServiceName;

    try {
      final sSnap = await FirebaseFirestore.instance
          .collection('clinics')
          .doc(uid)
          .collection('services')
          .orderBy('name')
          .get();
      services = sSnap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
      if (selectedServiceId.isEmpty && services.isNotEmpty) {
        final urg = services.firstWhere(
          (s) {
            final code = (s['code'] is String ? s['code'] as String : s['type'] is String ? s['type'] as String : '').toLowerCase();
            final name = (s['name'] is String ? s['name'] as String : s['name']?.toString() ?? '').toLowerCase();
            return code.contains('urgence') || name.contains('urgence');
          },
          orElse: () => services.first,
        );
        selectedServiceId = urg['id']?.toString() ?? '';
        selectedServiceName = (urg['name'] as String?) ?? defaultServiceName;
      }
    } catch (_) {}

    if (!context.mounted) return;
    if (services.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Aucun service créé : le responsable doit d\'abord créer les services de l\'établissement.'),
        backgroundColor: Color(0xFFDC2626),
      ));
      return;
    }

    await showDialog3D(
      context: context,
      builder: (ctx) => _AdmissionDialog(
        clinicId: uid,
        clinicName: clinicName,
        services: services,
        initialServiceId: selectedServiceId,
        initialServiceName: selectedServiceName,
        isUrgenceService: isUrgenceService,
        onAdmitted: onAdmitted,
      ),
    );
  }
}

class _AdmissionDialog extends StatefulWidget {
  const _AdmissionDialog({
    required this.clinicId,
    required this.clinicName,
    required this.services,
    required this.initialServiceId,
    required this.initialServiceName,
    required this.isUrgenceService,
    this.onAdmitted,
  });

  final String clinicId;
  final String clinicName;
  final List<Map<String, dynamic>> services;
  final String initialServiceId;
  final String initialServiceName;
  final bool isUrgenceService;
  final VoidCallback? onAdmitted;

  @override
  State<_AdmissionDialog> createState() => _AdmissionDialogState();
}

class _AdmissionDialogState extends State<_AdmissionDialog> {
  int _selectedTab = 0; // 0 = Avec compte Allô Docteur, 1 = Sans compte

  // Recherche patient
  final TextEditingController _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _matchingPatients = [];
  Map<String, dynamic>? _selectedPatient;
  bool _isSearching = false;

  // Formulaire sans compte
  final TextEditingController _directNameCtrl = TextEditingController();
  final TextEditingController _directPhoneCtrl = TextEditingController();
  final TextEditingController _directAgeCtrl = TextEditingController();

  // Champs communs
  final TextEditingController _motifCtrl = TextEditingController();
  late String _currentServiceId;
  late String _currentServiceName;
  late bool _isUrgence;
  String _triageColor = 'rouge'; // 'rouge', 'orange', 'jaune', 'vert'
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _currentServiceId = widget.initialServiceId;
    _currentServiceName = widget.initialServiceName;
    _isUrgence = widget.isUrgenceService;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _directNameCtrl.dispose();
    _directPhoneCtrl.dispose();
    _directAgeCtrl.dispose();
    _motifCtrl.dispose();
    super.dispose();
  }

  Future<void> _searchPatient(String query) async {
    final q = query.trim().toLowerCase();
    if (q.length < 2) {
      setState(() {
        _matchingPatients = [];
        _isSearching = false;
      });
      return;
    }

    setState(() => _isSearching = true);

    try {
      final snap = await FirebaseFirestore.instance.collection('users').limit(150).get();
      final qClean = q.replaceAll(' ', '');

      final results = snap.docs.where((d) {
        final data = d.data();
        final roleRaw = data['role'] ?? data['user_type'] ?? '';
        final role = (roleRaw is String ? roleRaw : roleRaw.toString()).toLowerCase();
        if (role == 'clinique' || role == 'pharmacie' || role == 'pharmacy') return false;

        final nameRaw = data['display_name'] ?? data['displayName'] ?? data['name'] ?? '';
        final name = (nameRaw is String ? nameRaw : nameRaw.toString()).toLowerCase();
        final phoneRaw = data['phone_number'] ?? data['phone'] ?? '';
        final phone = (phoneRaw is String ? phoneRaw : phoneRaw.toString()).replaceAll(' ', '');

        return name.contains(q) || (qClean.isNotEmpty && phone.contains(qClean));
      }).map((d) {
        final data = d.data();
        return {
          'uid': d.id,
          'name': (() {
            final v = data['display_name'] ?? data['displayName'] ?? data['name'] ?? 'Patient';
            return (v is String ? v : v.toString()).trim();
          })(),
          'phone': (() {
            final v = data['phone_number'] ?? data['phone'] ?? '';
            return (v is String ? v : v.toString()).trim();
          })(),
          'photo': (() {
            final v = data['photo_url'] ?? data['photoUrl'] ?? '';
            return (v is String ? v : v.toString()).trim();
          })(),
          'blood_group': (data['blood_group'] ?? data['groupe_sanguin'] ?? '').toString().trim(),
          'allergies': (data['allergies'] ?? '').toString().trim(),
        };
      }).toList();

      if (mounted) {
        setState(() {
          _matchingPatients = results;
          _isSearching = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _submitAdmission() async {
    final motif = _motifCtrl.text.trim();
    String patientUid = '';
    String patientName = '';
    String patientPhone = '';

    if (_selectedTab == 0) {
      // Cas 1 : Patient avec compte Allô Docteur
      if (_selectedPatient == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Veuillez sélectionner un patient avec compte.'), backgroundColor: Colors.orange),
        );
        return;
      }
      patientUid = _selectedPatient!['uid'] as String;
      patientName = _selectedPatient!['name'] as String;
      patientPhone = _selectedPatient!['phone'] as String;
    } else {
      // Cas 2 : Patient sans compte Allô Docteur
      patientName = _directNameCtrl.text.trim();
      patientPhone = _directPhoneCtrl.text.trim();
      if (patientName.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Veuillez saisir le nom du patient.'), backgroundColor: Colors.red),
        );
        return;
      }
      // Identifiant local pour patient non inscrit
      patientUid = 'direct_${DateTime.now().millisecondsSinceEpoch}';
    }

    setState(() => _isLoading = true);

    try {
      await EstablishmentService.openCareEpisode(
        clinicId: widget.clinicId,
        clinicName: widget.clinicName,
        serviceId: _currentServiceId,
        serviceName: _currentServiceName,
        patientUid: patientUid,
        patientName: patientName,
        patientPhone: patientPhone,
        actorUid: currentUserUid,
        actorName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Accueil / Soignant',
        accessMode: _isUrgence ? 'urgence' : 'code',
        motif: motif,
        triageColor: _isUrgence ? _triageColor : '',
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            _isUrgence
                ? '🚨 Patient $patientName admis en Urgence (Tri ${_triageColor.toUpperCase()}) ✓'
                : '🏥 Patient $patientName admis en $_currentServiceName ✓',
          ),
          backgroundColor: const Color(0xFF007560),
        ));
        widget.onAdmitted?.call();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de l\'admission : $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      actionsPadding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _isUrgence ? Colors.red.shade100 : const Color(0xFFE0F2F1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _isUrgence ? Icons.emergency_rounded : Icons.person_add_alt_1_rounded,
              color: _isUrgence ? const Color(0xFFDC2626) : const Color(0xFF007560),
              size: 22,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isUrgence ? 'Admission aux Urgences' : 'Admission Patient',
                  style: GoogleFonts.outfit(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Service : $_currentServiceName',
                  style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: MediaQuery.of(context).size.width > 500 ? 460 : double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── SÉLECTEUR DE MODE (Avec compte vs Sans compte) ──
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => setState(() => _selectedTab = 0),
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: _selectedTab == 0 ? const Color(0xFF007560) : Colors.transparent,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          alignment: Alignment.center,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.app_registration_rounded,
                                size: 16,
                                color: _selectedTab == 0 ? Colors.white : Colors.black87,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Avec compte Allô Docteur',
                                style: GoogleFonts.outfit(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: _selectedTab == 0 ? Colors.white : Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: () => setState(() => _selectedTab = 1),
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: _selectedTab == 1 ? const Color(0xFF007560) : Colors.transparent,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          alignment: Alignment.center,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.edit_note_rounded,
                                size: 16,
                                color: _selectedTab == 1 ? Colors.white : Colors.black87,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Sans compte (Saisie)',
                                style: GoogleFonts.outfit(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: _selectedTab == 1 ? Colors.white : Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ─── ONGLET 0 : AVEC COMPTE ALLÔ DOCTEUR ───
              if (_selectedTab == 0) ...[
                if (_selectedPatient == null) ...[
                  Field3D(child: TextField(
                    controller: _searchCtrl,
                    onChanged: _searchPatient,
                    decoration: InputDecoration(
                      labelText: 'Rechercher le patient (Nom ou Téléphone)',
                      hintText: 'Ex: 06 123 45 67 ou Cora...',
                      prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF007560)),
                      suffixIcon: _isSearching
                          ? const Padding(padding: EdgeInsets.all(10), child: SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)))
                          : (_searchCtrl.text.isNotEmpty
                              ? IconButton3D(
                                  icon: const Icon(Icons.clear, size: 18),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    _searchPatient('');
                                  },
                                )
                              : null),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      isDense: true,
                    ),
                  )),
                  const SizedBox(height: 8),
                  if (_matchingPatients.isNotEmpty)
                    Container(
                      constraints: const BoxConstraints(maxHeight: 180),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: ListView3D.separated(
                        shrinkWrap: true,
                        itemCount: _matchingPatients.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final p = _matchingPatients[i];
                          return ListTile(
                            dense: true,
                            leading: CircleAvatar(
                              radius: 16,
                              backgroundColor: const Color(0xFF007560).withOpacity(0.15),
                              child: Text(
                                (p['name'] as String).isNotEmpty ? (p['name'] as String)[0].toUpperCase() : 'P',
                                style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: const Color(0xFF007560)),
                              ),
                            ),
                            title: Text(p['name'] as String, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13)),
                            subtitle: Text(
                              '${p['phone']}${(p['blood_group'] as String).isNotEmpty ? " · Groupe: ${p['blood_group']}" : ""}',
                              style: GoogleFonts.outfit(fontSize: 11),
                            ),
                            trailing: const Icon(Icons.check_circle_outline, color: Color(0xFF007560), size: 18),
                            onTap: () {
                              setState(() {
                                _selectedPatient = p;
                                _matchingPatients = [];
                                _searchCtrl.clear();
                              });
                            },
                          );
                        },
                      ),
                    )
                  else if (_searchCtrl.text.length >= 2 && !_isSearching)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, size: 16, color: Colors.grey.shade600),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Aucun compte trouvé. Vous pouvez basculer sur "Sans compte" pour admettre directement.',
                              style: GoogleFonts.outfit(fontSize: 11.5, color: Colors.grey.shade700),
                            ),
                          ),
                        ],
                      ),
                    ),
                ] else ...[
                  // Carte du patient sélectionné
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F2F1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF007560), width: 1.5),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: const Color(0xFF007560),
                          child: Text(
                            (_selectedPatient!['name'] as String).isNotEmpty
                                ? (_selectedPatient!['name'] as String)[0].toUpperCase()
                                : 'P',
                            style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    _selectedPatient!['name'] as String,
                                    style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(Icons.verified, color: Color(0xFF007560), size: 16),
                                ],
                              ),
                              Text(
                                'Tél : ${_selectedPatient!['phone']}',
                                style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade800),
                              ),
                              if ((_selectedPatient!['blood_group'] as String).isNotEmpty)
                                Text(
                                  'Groupe : ${_selectedPatient!['blood_group']}',
                                  style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.red.shade800),
                                ),
                            ],
                          ),
                        ),
                        IconButton3D(
                          tooltip: 'Changer de patient',
                          icon: const Icon(Icons.change_circle_outlined, color: Colors.grey),
                          onPressed: () => setState(() => _selectedPatient = null),
                        ),
                      ],
                    ),
                  ),
                ],
              ] else ...[
                // ─── ONGLET 1 : SANS COMPTE (SAISIE DIRECTE) ───
                Container(
                  padding: const EdgeInsets.all(8),
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.amber.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 16, color: Colors.amber.shade900),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Patient non inscrit sur Allô Docteur : son dossier et sa prise en charge seront enregistrés dans votre établissement.',
                          style: GoogleFonts.outfit(fontSize: 11, color: Colors.amber.shade900),
                        ),
                      ),
                    ],
                  ),
                ),
                Field3D(child: TextField(
                  controller: _directNameCtrl,
                  decoration: InputDecoration(
                    labelText: 'Nom & Prénom du patient *',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    isDense: true,
                  ),
                )),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Field3D(child: TextField(
                        controller: _directPhoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: 'Téléphone (optionnel)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          isDense: true,
                        ),
                      )),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: Field3D(child: TextField(
                        controller: _directAgeCtrl,
                        decoration: InputDecoration(
                          labelText: 'Âge (ex: 28)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          isDense: true,
                        ),
                      )),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 14),

              // ─── TRI COULEUR (SI URGENCES) ───
              if (_isUrgence) ...[
                Text(
                  'Niveau de tri de l\'urgence :',
                  style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _buildTriageChip('rouge', '🔴 Rouge (Vital)', Colors.red),
                    _buildTriageChip('orange', '🟠 Orange', Colors.orange),
                    _buildTriageChip('jaune', '🟡 Jaune', Colors.amber.shade700),
                    _buildTriageChip('vert', '🟢 Vert', const Color(0xFF00A884)),
                  ],
                ),
                const SizedBox(height: 12),
              ],

              // ─── CHOIX DU SERVICE SI PLUSIEURS DISPONIBLES ───
              if (widget.services.length > 1) ...[
                DropdownButtonFormField<String>(
                  value: _currentServiceId,
                  decoration: InputDecoration(
                    labelText: 'Service d\'accueil',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    isDense: true,
                  ),
                  items: widget.services
                      .map((s) => DropdownMenuItem(
                            value: s['id'] as String,
                            child: Text(
                              (s['name'] as String?) ?? 'Service',
                              style: GoogleFonts.outfit(fontSize: 13),
                            ),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      final found = widget.services.firstWhere((s) => s['id'] == v);
                      final sName = (found['name'] as String?) ?? 'Service';
                      setState(() {
                        _currentServiceId = v;
                        _currentServiceName = sName;
                        _isUrgence = sName.toLowerCase().contains('urgence');
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),
              ],

              // ─── MOTIF D'ADMISSION ───
              Field3D(child: TextField(
                controller: _motifCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Motif d\'admission / Symptômes',
                  hintText: 'Ex: Fièvre aiguë, accident de la voie publique, douleur...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  isDense: true,
                ),
              )),
            ],
          ),
        ),
      ),
      actions: [
        TextButton3D(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey)),
        ),
        ElevatedButton3D(
          style: ElevatedButton.styleFrom(
            backgroundColor: _isUrgence ? const Color(0xFFDC2626) : const Color(0xFF007560),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
          onPressed: _isLoading ? null : _submitAdmission,
          child: _isLoading
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : Text(
                  _selectedTab == 0 ? 'Admettre le patient' : 'Créer la prise en charge',
                  style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
                ),
        ),
      ],
    );
  }

  Widget _buildTriageChip(String value, String label, Color color) {
    final isSelected = _triageColor == value;
    return ChoiceChip(
      label: Text(
        label,
        style: GoogleFonts.outfit(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: isSelected ? Colors.white : color,
        ),
      ),
      selected: isSelected,
      selectedColor: color,
      backgroundColor: color.withOpacity(0.12),
      onSelected: (_) => setState(() => _triageColor = value),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
    );
  }
}
