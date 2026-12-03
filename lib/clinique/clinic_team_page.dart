import 'package:cloud_firestore/cloud_firestore.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/components/header_waves_background.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/establishment_service.dart';
import '/components/clinic_member_card_widget.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';

class ClinicTeamPage extends StatefulWidget {
  const ClinicTeamPage({super.key});

  @override
  State<ClinicTeamPage> createState() => _ClinicTeamPageState();
}

class _ClinicTeamPageState extends State<ClinicTeamPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  int _displayedCount = 15;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _showAddStaffDialog(BuildContext context) async {
    final searchCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String? selectedUserUid;
    bool manualMode = true;
    String? errorMessage;

    const roles = [
      {'value': 'chef_service', 'label': 'Chef de service'},
      {'value': 'medecin', 'label': 'Médecin titulaire'},
      {'value': 'interne', 'label': 'Interne / Stagiaire'},
      {'value': 'infirmier', 'label': 'Infirmier(e)'},
      {'value': 'aide_soignant', 'label': 'Aide-soignant(e)'},
      {'value': 'biologiste', 'label': 'Biologiste'},
      {'value': 'technicien', 'label': 'Technicien de labo'},
      {'value': 'accueil', 'label': 'Accueil / Secrétariat'},
      {'value': 'caisse', 'label': 'Caissier(e)'},
    ];

    String selectedRole = 'medecin';
    final uid = currentUserUid.isNotEmpty ? currentUserUid : 'current_clinic';
    List<Map<String, dynamic>> services = [];
    String? selectedServiceId;
    String selectedServiceName = '';
    List<Map<String, dynamic>> existingAccounts = [];

    try {
      final results = await Future.wait([
        FirebaseFirestore.instance.collection('clinics').doc(uid).collection('services').orderBy('name').get(),
        FirebaseFirestore.instance.collection('users').limit(200).get(),
      ]);

      final svcSnap = results[0];
      services = svcSnap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
      if (services.isNotEmpty) {
        selectedServiceId = services.first['id'] as String?;
        selectedServiceName = (services.first['name'] as String?) ?? '';
      }

      final usersSnap = results[1];
      existingAccounts = usersSnap.docs.where((d) {
        if (d.id == uid) return false;
        final data = d.data();
        final r = ((data['role'] ?? data['user_type'] ?? '') as String).toLowerCase();
        if (r == 'clinique' || r == 'pharmacie' || r == 'pharmacy') return false;
        final n = ((data['display_name'] ?? data['displayName'] ?? '') as String).trim();
        final p = ((data['phone_number'] ?? data['phone'] ?? '') as String).trim();
        return n.isNotEmpty || p.isNotEmpty;
      }).map((d) {
        final data = d.data();
        return {
          'uid': d.id,
          'name': ((data['display_name'] ?? data['displayName'] ?? 'Utilisateur') as String).trim(),
          'phone': ((data['phone_number'] ?? data['phone'] ?? '') as String).trim(),
          'specialty': ((data['specialty'] ?? data['role'] ?? '') as String).trim(),
        };
      }).toList();
    } catch (_) {}

    if (!context.mounted) return;

    await showDialog3D(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final q = searchCtrl.text.trim().toLowerCase();
          final matches = q.isEmpty
              ? <Map<String, dynamic>>[]
              : existingAccounts.where((u) {
                  final uName = (u['name'] as String).toLowerCase();
                  final uPhone = (u['phone'] as String).toLowerCase().replaceAll(' ', '');
                  final qClean = q.replaceAll(' ', '');
                  return uName.contains(q) || (qClean.isNotEmpty && uPhone.contains(qClean));
                }).take(5).toList();

          final bool accountSelected = selectedUserUid != null;
          final bool showFields = accountSelected || manualMode;

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: FlutterFlowTheme.of(context).warning.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.person_add_alt_1, color: FlutterFlowTheme.of(context).warning, size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Inscrire un Collaborateur',
                    style: GoogleFonts.outfit(fontSize: 17, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (errorMessage != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFDEDED),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFF44336).withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, color: Color(0xFFF44336), size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(errorMessage!,
                                style: GoogleFonts.outfit(fontSize: 12, color: const Color(0xFFC62828), fontWeight: FontWeight.w500)),
                          ),
                          InkWell(
                            onTap: () => setDialogState(() => errorMessage = null),
                            child: const Icon(Icons.close, size: 14, color: Color(0xFFC62828)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (false && !accountSelected) ...[
                    Text('Rechercher dans Allô Docteur',
                        style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Field3D(child: TextField(
                      controller: searchCtrl,
                      autofocus: true,
                      onChanged: (_) => setDialogState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Nom ou numéro de téléphone...',
                        prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF007560)),
                        filled: true,
                        fillColor: const Color(0xFFF3FAF8),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    )),
                    if (matches.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF007560).withValues(alpha: 0.3)),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: matches.map((u) {
                            final uName = u['name'] as String;
                            final uPhone = u['phone'] as String;
                            final uSpec = u['specialty'] as String;
                            return ListTile(
                              dense: true,
                              leading: CircleAvatar(
                                radius: 16,
                                backgroundColor: const Color(0xFF007560),
                                child: Text(uName.isNotEmpty ? uName[0].toUpperCase() : '?',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                              ),
                              title: Text(uName, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13)),
                              subtitle: Text(
                                '${uPhone.isNotEmpty ? uPhone : "Sans tél"}${uSpec.isNotEmpty ? " · $uSpec" : ""}',
                                style: GoogleFonts.outfit(fontSize: 11, color: Colors.grey.shade600),
                              ),
                              trailing: const Icon(Icons.touch_app_rounded, size: 18, color: Color(0xFF007560)),
                              onTap: () {
                                setDialogState(() {
                                  selectedUserUid = u['uid'] as String;
                                  nameCtrl.text = uName;
                                  phoneCtrl.text = uPhone;
                                  searchCtrl.clear();
                                  manualMode = false;
                                  errorMessage = null;
                                });
                              },
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton3D.icon(
                        onPressed: () => setDialogState(() => manualMode = true),
                        icon: const Icon(Icons.edit_outlined, size: 15),
                        label: Text('Saisir manuellement', style: GoogleFonts.outfit(fontSize: 12)),
                      ),
                    ),
                  ],
                  if (accountSelected) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00A884).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text('${nameCtrl.text} (${phoneCtrl.text})',
                                style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13)),
                          ),
                          InkWell(
                            onTap: () => setDialogState(() {
                              selectedUserUid = null;
                              nameCtrl.clear();
                              phoneCtrl.clear();
                            }),
                            child: const Icon(Icons.close, size: 18, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (manualMode && !accountSelected) ...[
                    Field3D(child: TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: 'Nom et Prénom *',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    )),
                    const SizedBox(height: 10),
                    Field3D(child: TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: 'Adresse e-mail *',
                        hintText: 'Ex: medecin@clinique.com',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    )),
                    const SizedBox(height: 12),
                  ],
                  if (showFields) ...[
                    if (services.isNotEmpty)
                      DropdownButtonFormField<String>(
                        initialValue: selectedServiceId,
                        decoration: InputDecoration(
                          labelText: 'Service *',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        items: services
                            .map((s) => DropdownMenuItem<String>(
                                  value: s['id'] as String?,
                                  child: Text((s['name'] as String?) ?? '', style: GoogleFonts.outfit(fontSize: 14)),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            final svc = services.firstWhere((s) => s['id'] == val, orElse: () => {});
                            setDialogState(() {
                              selectedServiceId = val;
                              selectedServiceName = (svc['name'] as String?) ?? '';
                            });
                          }
                        },
                      ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedRole,
                      decoration: InputDecoration(
                        labelText: 'Rôle *',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      items: roles
                          .map((r) => DropdownMenuItem<String>(
                                value: r['value'],
                                child: Text(r['label']!, style: GoogleFonts.outfit(fontSize: 14)),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setDialogState(() => selectedRole = val);
                      },
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton3D(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey)),
              ),
              if (showFields)
                ElevatedButton3D(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF007560)),
                  onPressed: () async {
                    final name = nameCtrl.text.trim();
                    final phone = phoneCtrl.text.trim();
                    if (name.isEmpty) {
                      setDialogState(() => errorMessage = 'Veuillez renseigner le nom du praticien.');
                      return;
                    }
                    if (phone.isEmpty && selectedUserUid == null) {
                      setDialogState(() => errorMessage = 'L\'adresse e-mail est requise.');
                      return;
                    }
                    if (selectedServiceId == null) {
                      setDialogState(() => errorMessage = 'Veuillez sélectionner un service.');
                      return;
                    }
                    final clinicName = currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Établissement';
                    if (phone.contains('@')) {
                      try {
                        final defPwd = await EstablishmentService.registerStaffMember(
                          clinicId: uid,
                          clinicName: clinicName,
                          serviceId: selectedServiceId!,
                          serviceName: selectedServiceName,
                          fullName: name,
                          email: phone,
                          role: selectedRole,
                        );
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text('$name inscrit dans $selectedServiceName ✓ · Mot de passe par défaut : $defPwd (e-mail envoyé)'),
                            backgroundColor: const Color(0xFF007560),
                            duration: const Duration(seconds: 6),
                          ));
                        }
                      } catch (e) {
                        setDialogState(() => errorMessage = 'Erreur inscription : $e');
                      }
                      return;
                    }
                    await EstablishmentService.inviteMember(
                      clinicId: uid,
                      clinicName: clinicName,
                      memberName: name,
                      phone: phone,
                      serviceId: selectedServiceId!,
                      serviceName: selectedServiceName,
                      role: selectedRole,
                      userUid: selectedUserUid,
                    );
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text('Invitation envoyée à $name ✓'),
                        backgroundColor: const Color(0xFF00A884),
                      ));
                    }
                  },
                  child: Text('Inscrire', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
          flexibleSpace: const HeaderWavesBackground(),
        foregroundColor: Colors.white,
        title: Text3D(child: Text('Équipe du personnel', style: GoogleFonts.outfit(fontWeight: FontWeight.bold))),
        actions: [
          TextButton3D.icon(
            onPressed: () => _showAddStaffDialog(context),
            icon: const Icon(Icons.person_add_alt_1_rounded, color: Colors.white, size: 18),
            label: Text('Inscrire', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Field3D(child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Rechercher un membre, rôle ou service...',
                prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF007560)),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
              ),
            )),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: currentUserUid.isNotEmpty
                  ? FirebaseFirestore.instance.collection('clinics').doc(currentUserUid).collection('staff').snapshots()
                  : const Stream.empty(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Color(0xFF007560)));
                }
                final docs = snap.data?.docs ?? [];
                final q = _searchCtrl.text.trim().toLowerCase();
                final filtered = docs.where((d) {
                  final data = d.data();
                  final name = (data['name'] as String? ?? '').toLowerCase();
                  final role = (data['role'] as String? ?? '').toLowerCase();
                  final svc = (data['service_name'] as String? ?? '').toLowerCase();
                  final spec = (data['specialty'] as String? ?? '').toLowerCase();
                  return q.isEmpty || name.contains(q) || role.contains(q) || svc.contains(q) || spec.contains(q);
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.group_outlined, size: 52, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          Text(
                            docs.isEmpty
                                ? 'Aucun membre enregistré dans votre personnel'
                                : 'Aucun collaborateur ne correspond à votre recherche',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.outfit(fontSize: 14, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final visible = filtered.take(_displayedCount).toList();
                return ListView3D.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: visible.length + (filtered.length > _displayedCount ? 1 : 0),
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    if (index == visible.length) {
                      return OutlinedButton3D.icon(
                        onPressed: () => setState(() => _displayedCount += 15),
                        icon: const Icon(Icons.expand_more_rounded, color: Color(0xFF007560)),
                        label: Text('Voir plus (${filtered.length - _displayedCount} restant(s))',
                            style: GoogleFonts.outfit(color: const Color(0xFF007560), fontWeight: FontWeight.w600)),
                      );
                    }
                    final staffDoc = visible[index];
                    final data = staffDoc.data();
                    final staffId = staffDoc.id;
                    final name = (data['name'] as String?) ?? 'Praticien';
                    final phone = (data['phone'] as String?) ?? '';

                    return ClinicMemberCardWidget(
                      name: name,
                      specialty: data['specialty'] as String?,
                      role: data['role'] as String?,
                      serviceName: data['service_name'] as String?,
                      invitationStatus: data['status'] as String?,
                      photoProfile: data['photo_url'] as String?,
                      isActive: (data['is_active'] as bool?) ?? true,
                      onDelete: () async {
                        if (currentUserUid.isNotEmpty) {
                          final memberUid = (data['user_uid'] as String?) ?? '';
                          await EstablishmentService.revokeMemberAccess(
                            clinicId: currentUserUid,
                            staffId: staffId,
                            userUid: memberUid,
                            deleteCompletely: true,
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('$name a été retiré et son accès révoqué.')),
                            );
                          }
                        }
                      },
                      onToggleActive: (newVal) async {
                        if (currentUserUid.isNotEmpty) {
                          final memberUid = (data['user_uid'] as String?) ?? '';
                          if (newVal) {
                            await EstablishmentService.restoreMemberAccess(
                              clinicId: currentUserUid,
                              staffId: staffId,
                              userUid: memberUid,
                            );
                          } else {
                            await EstablishmentService.revokeMemberAccess(
                              clinicId: currentUserUid,
                              staffId: staffId,
                              userUid: memberUid,
                              deleteCompletely: false,
                            );
                          }
                        }
                      },
                      contactClinic: () async {
                        if (phone.isNotEmpty) {
                          await launchURL('tel:$phone');
                        }
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
