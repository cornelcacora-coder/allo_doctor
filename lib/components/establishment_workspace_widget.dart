import 'package:cloud_firestore/cloud_firestore.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/establishment_service.dart';
import '/clinique/clinic_d_m_p/clinic_d_m_p_widget.dart';
import '/clinique/service_workspace_page.dart';
import '/components/episode_attending_panel.dart';

/// Espace de travail Établissement pour le soignant (Garde, Patients du service,
/// Invitations inter-services et Relève d'équipe).
/// S'affiche uniquement si le soignant est membre actif d'au moins un établissement.
class EstablishmentWorkspaceWidget extends StatelessWidget {
  const EstablishmentWorkspaceWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = currentUserUid;
    if (uid.isEmpty) return const SizedBox.shrink();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('establishment_memberships')
          .where('user_uid', isEqualTo: uid)
          .where('status', isEqualTo: 'active')
          .snapshots(),
      builder: (context, snap) {
        final memberships = snap.data?.docs ?? [];
        if (memberships.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Row(
                children: [
                  const Icon(Icons.local_hospital_rounded, color: Color(0xFF007560), size: 18),
                  const SizedBox(width: 6),
                  Text(
                    'MES ÉTABLISSEMENTS & GARDES',
                    style: GoogleFonts.outfit(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                      color: const Color(0xFF007560),
                    ),
                  ),
                ],
              ),
            ),
            ...memberships.map((doc) => _MembershipServiceCard(
                  key: ValueKey(doc.id),
                  membership: doc.data(),
                  userUid: uid,
                )),
          ],
        );
      },
    );
  }
}

class _MembershipServiceCard extends StatefulWidget {
  const _MembershipServiceCard({
    super.key,
    required this.membership,
    required this.userUid,
  });

  final Map<String, dynamic> membership;
  final String userUid;

  @override
  State<_MembershipServiceCard> createState() => _MembershipServiceCardState();
}

class _MembershipServiceCardState extends State<_MembershipServiceCard> {
  bool _toggling = false;

  String get clinicId => (widget.membership['clinic_id'] as String?) ?? '';
  String get clinicName => (widget.membership['clinic_name'] as String?) ?? 'Établissement';
  String get serviceId => (widget.membership['service_id'] as String?) ?? '';
  String get serviceName => (widget.membership['service_name'] as String?) ?? 'Service';
  String get role => (widget.membership['role'] as String?) ?? 'medecin';
  bool get isOnDuty => (widget.membership['is_on_duty'] as bool?) ?? false;

  Future<void> _toggleDuty(bool val) async {
    setState(() => _toggling = true);
    try {
      await EstablishmentService.setDutyStatus(
        clinicId: clinicId,
        userUid: widget.userUid,
        isOnDuty: val,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(val
              ? '🟢 Prise de garde activée pour $serviceName'
              : '⚪ Garde terminée pour $serviceName'),
          backgroundColor: val ? const Color(0xFF007560) : Colors.grey.shade700,
        ));
      }
    } on StateError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.message),
          backgroundColor: Colors.red.shade700,
          duration: const Duration(seconds: 6),
        ));
      }
    } finally {
      if (mounted) setState(() => _toggling = false);
    }
  }

  /// Dialogue d'admission d'un patient dans ce service
  Future<void> _showAdmitPatientDialog() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final motifCtrl = TextEditingController();
    final alertCtrl = TextEditingController();
    String accessMode = 'code';

    await showDialog3D(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text3D(child: Text('Admettre dans $serviceName',
              style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 17))),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Field3D(child: TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: 'Nom du patient *',
                    prefixIcon: const Icon(Icons.person_outline),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                )),
                const SizedBox(height: 10),
                Field3D(child: TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Téléphone / ID patient',
                    prefixIcon: const Icon(Icons.phone_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                )),
                const SizedBox(height: 10),
                Field3D(child: TextField(
                  controller: motifCtrl,
                  decoration: InputDecoration(
                    labelText: 'Motif d\'admission',
                    prefixIcon: const Icon(Icons.medical_information_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                )),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: accessMode,
                  decoration: InputDecoration(
                    labelText: 'Mode d\'ouverture du dossier',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'code', child: Text('Accord patient (Code / QR)')),
                    DropdownMenuItem(value: 'urgence', child: Text('Ouverture d\'urgence (Tracée)')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => accessMode = v);
                  },
                ),
                const SizedBox(height: 10),
                Field3D(child: TextField(
                  controller: alertCtrl,
                  decoration: InputDecoration(
                    labelText: 'Alerte clinique (optionnel)',
                    hintText: 'Ex: Allergie pénicilline, Diabète',
                    prefixIcon: const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                )),
              ],
            ),
          ),
          actions: [
            TextButton3D(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey)),
            ),
            ElevatedButton3D(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF007560),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                final pName = nameCtrl.text.trim();
                if (pName.isEmpty) return;

                final pPhone = phoneCtrl.text.trim();
                String resolvedPatientUid = pPhone.isNotEmpty ? pPhone : 'patient_${DateTime.now().millisecondsSinceEpoch}';

                // Tente de retrouver le patient dans 'users' par téléphone
                if (pPhone.isNotEmpty) {
                  final uSnap = await FirebaseFirestore.instance
                      .collection('users')
                      .where('phone_number', isEqualTo: pPhone)
                      .limit(1)
                      .get();
                  if (uSnap.docs.isNotEmpty) {
                    resolvedPatientUid = uSnap.docs.first.id;
                  }
                }

                await EstablishmentService.openCareEpisode(
                  clinicId: clinicId,
                  clinicName: clinicName,
                  serviceId: serviceId,
                  serviceName: serviceName,
                  patientUid: resolvedPatientUid,
                  patientName: pName,
                  patientPhone: pPhone,
                  actorUid: widget.userUid,
                  actorName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Soignant',
                  accessMode: accessMode,
                  motif: motifCtrl.text,
                  alertNote: alertCtrl.text,
                );

                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  final msg = accessMode == 'urgence'
                      ? 'Dossier ouvert en urgence pour $pName ($serviceName) — patient informé ✓'
                      : (resolvedPatientUid.isNotEmpty
                          ? 'Demande d\'accès envoyée au patient $pName ($serviceName) ✓'
                          : 'Dossier ouvert pour $pName dans $serviceName ✓');
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(msg),
                    backgroundColor: const Color(0xFF007560),
                  ));
                }
              },
              child: Text('Ouvrir le dossier', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  /// Dialogue pour inviter un autre service (Avis, Transfert, Examen)
  Future<void> _showInviteServiceDialog(Map<String, dynamic> episode, String episodeId) async {
    final msgCtrl = TextEditingController();
    final ageCtrl = TextEditingController();
    String selectedType = 'avis';
    String selectedUrgency = 'dans_l_heure';
    final selectedScopes = <String>{'Consultation du jour', 'Constantes'};
    const availableScopes = [
      'Consultation du jour',
      'Constantes',
      'Examens / Résultats',
      'Antécédents',
    ];

    final servicesSnap = await FirebaseFirestore.instance
        .collection('clinics')
        .doc(clinicId)
        .collection('services')
        .orderBy('name')
        .get();

    final otherServices = servicesSnap.docs
        .where((d) => d.id != serviceId)
        .map((d) => {'id': d.id, 'name': (d.data()['name'] as String?) ?? 'Service'})
        .toList();

    // Autres établissements disponibles (ex: CHU, Hôpital de base, Clinique)
    final clinicsSnap = await FirebaseFirestore.instance.collection('clinics').limit(40).get();
    final List<Map<String, dynamic>> externalClinics = [];
    for (final c in clinicsSnap.docs) {
      if (c.id == clinicId) continue;
      final cData = c.data();
      final cName = (cData['name'] as String?) ?? 'Établissement';
      int freeBeds = 0;
      try {
        final bSnap = await c.reference.collection('beds').where('status', isEqualTo: 'libre').get();
        freeBeds = bSnap.size;
      } catch (_) {}
      externalClinics.add({
        'id': c.id,
        'name': cName,
        'free_beds': freeBeds,
      });
    }

    if (!mounted) return;
    if (otherServices.isEmpty && externalClinics.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucun autre service ou établissement disponible.')),
      );
      return;
    }

    bool isExternal = otherServices.isEmpty;
    String targetId = otherServices.isNotEmpty ? otherServices.first['id']! : 'urgences';
    String targetName = otherServices.isNotEmpty ? otherServices.first['name']! : 'Urgences / Accueil';
    String targetClinicId = externalClinics.isNotEmpty ? externalClinics.first['id'] as String : clinicId;
    String targetClinicName = externalClinics.isNotEmpty ? externalClinics.first['name'] as String : clinicName;
    List<Map<String, String>> externalServices = [
      {'id': 'urgences', 'name': 'Urgences / Accueil'},
      {'id': 'medecine_generale', 'name': 'Médecine générale'},
      {'id': 'chirurgie', 'name': 'Chirurgie'},
      {'id': 'pediatrie', 'name': 'Pédiatrie'},
    ];

    await showDialog3D(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text3D(child: Text('Inviter un service / établissement', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 17))),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (otherServices.isNotEmpty && externalClinics.isNotEmpty) ...[
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('Même établissement')),
                      ButtonSegment(value: true, label: Text('Autre établissement')),
                    ],
                    selected: {isExternal},
                    onSelectionChanged: (sel) {
                      setDialogState(() {
                        isExternal = sel.first;
                        if (!isExternal && otherServices.isNotEmpty) {
                          targetId = otherServices.first['id']!;
                          targetName = otherServices.first['name']!;
                        } else if (isExternal && externalServices.isNotEmpty) {
                          targetId = externalServices.first['id']!;
                          targetName = externalServices.first['name']!;
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                ],
                DropdownButtonFormField<String>(
                  value: selectedType,
                  decoration: InputDecoration(
                    labelText: 'Type de demande',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'avis', child: Text('Demande d\'avis spécialisé')),
                    DropdownMenuItem(value: 'transfert', child: Text('Transfert du patient')),
                    DropdownMenuItem(value: 'examen', child: Text('Demande d\'examen (Labo / Imagerie)')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedType = v);
                  },
                ),
                const SizedBox(height: 10),
                if (isExternal) ...[
                  DropdownButtonFormField<String>(
                    value: targetClinicId,
                    decoration: InputDecoration(
                      labelText: 'Établissement destinataire (lits libres)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    items: externalClinics
                        .map((c) => DropdownMenuItem<String>(
                              value: c['id'] as String,
                              child: Text(
                                '${c['name']} (${c['free_beds']} lit(s) libre(s))',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ))
                        .toList(),
                    onChanged: (v) async {
                      if (v == null) return;
                      final found = externalClinics.firstWhere((c) => c['id'] == v);
                      final svcSnap = await FirebaseFirestore.instance
                          .collection('clinics')
                          .doc(v)
                          .collection('services')
                          .orderBy('name')
                          .get();
                      setDialogState(() {
                        targetClinicId = v;
                        targetClinicName = found['name'] as String;
                        if (svcSnap.docs.isNotEmpty) {
                          externalServices = svcSnap.docs
                              .map((d) => {'id': d.id, 'name': (d.data()['name'] as String?) ?? 'Service'})
                              .toList();
                        }
                        targetId = externalServices.first['id']!;
                        targetName = externalServices.first['name']!;
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: targetId,
                    decoration: InputDecoration(
                      labelText: 'Service destinataire',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    items: externalServices
                        .map((s) => DropdownMenuItem(value: s['id'], child: Text(s['name']!, overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        final found = externalServices.firstWhere((s) => s['id'] == v);
                        setDialogState(() {
                          targetId = v;
                          targetName = found['name']!;
                        });
                      }
                    },
                  ),
                ] else
                  DropdownButtonFormField<String>(
                    value: targetId,
                    decoration: InputDecoration(
                      labelText: 'Service destinataire',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    items: otherServices
                        .map((s) => DropdownMenuItem(value: s['id'], child: Text(s['name']!, overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        final found = otherServices.firstWhere((s) => s['id'] == v);
                        setDialogState(() {
                          targetId = v;
                          targetName = found['name']!;
                        });
                      }
                    },
                  ),
                if (isExternal)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '🔒 Envoi externe : l\'accord préalable du patient sera demandé.',
                      style: GoogleFonts.outfit(fontSize: 11, color: Colors.deepOrange.shade700, fontWeight: FontWeight.w600),
                    ),
                  ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: selectedUrgency,
                  decoration: InputDecoration(
                    labelText: 'Urgence & Échéance',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'dans_l_heure', child: Text('Dans l\'heure (échéance 1h)')),
                    DropdownMenuItem(value: 'aujourdhui', child: Text('Aujourd\'hui (échéance 12h)')),
                    DropdownMenuItem(value: 'programmee', child: Text('Programmée (échéance 48h)')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedUrgency = v);
                  },
                ),
                const SizedBox(height: 10),
                Field3D(child: TextField(
                  controller: ageCtrl,
                  decoration: InputDecoration(
                    labelText: 'Âge du patient (ex: 4 ans, 38 ans)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                )),
                const SizedBox(height: 10),
                Field3D(child: TextField(
                  controller: msgCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Motif / Question clinique *',
                    hintText: 'Précisez la demande...',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                )),
                const SizedBox(height: 12),
                Text('CE QUE JE PARTAGE :',
                    style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFF007560))),
                ...availableScopes.map((scope) => CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: const Color(0xFF007560),
                      title: Text(scope, style: GoogleFonts.outfit(fontSize: 12.5)),
                      value: selectedScopes.contains(scope),
                      onChanged: (checked) {
                        setDialogState(() {
                          if (checked == true) {
                            selectedScopes.add(scope);
                          } else {
                            selectedScopes.remove(scope);
                          }
                        });
                      },
                    )),
              ],
            ),
          ),
          actions: [
            TextButton3D(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey)),
            ),
            ElevatedButton3D(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF007560),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                if (msgCtrl.text.trim().isEmpty) return;
                await EstablishmentService.sendServiceInvitation(
                  episodeId: episodeId,
                  clinicId: clinicId,
                  clinicName: clinicName,
                  patientUid: (episode['patient_uid'] as String?) ?? '',
                  patientName: (episode['patient_name'] as String?) ?? 'Patient',
                  fromServiceId: serviceId,
                  fromServiceName: serviceName,
                  toServiceId: targetId,
                  toServiceName: targetName,
                  type: selectedType,
                  message: msgCtrl.text,
                  senderUid: widget.userUid,
                  senderName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Soignant',
                  urgency: selectedUrgency,
                  sharedScopes: selectedScopes.toList(),
                  patientAge: ageCtrl.text.trim(),
                  targetClinicId: isExternal ? targetClinicId : clinicId,
                  targetClinicName: isExternal ? targetClinicName : clinicName,
                  isExternal: isExternal,
                );
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text('Invitation ($selectedType) envoyée à $targetName ✓'),
                    backgroundColor: const Color(0xFF007560),
                  ));
                }
              },
              child: Text('Envoyer', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  /// Refus motivé obligatoire
  Future<void> _showRejectReasonDialog(String invitationId) async {
    final reasonCtrl = TextEditingController();
    await showDialog3D(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text3D(child: Text('Motiver le refus', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16))),
        content: Field3D(child: TextField(
          controller: reasonCtrl,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: 'Raison du refus *',
            hintText: 'Ex: Service complet, relève vers un autre spécialiste...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        )),
        actions: [
          TextButton3D(onPressed: () => Navigator.pop(ctx), child: Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey))),
          ElevatedButton3D(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              if (reasonCtrl.text.trim().isEmpty) return;
              await EstablishmentService.respondServiceInvitation(
                invitationId: invitationId,
                accept: false,
                responderUid: widget.userUid,
                responderName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Soignant',
                rejectionReason: reasonCtrl.text,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text('Confirmer le refus', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  /// Rediriger une invitation vers un autre service en gardant la trace
  Future<void> _showRedirectDialog(String invitationId) async {
    final reasonCtrl = TextEditingController();
    final servicesSnap = await FirebaseFirestore.instance
        .collection('clinics')
        .doc(clinicId)
        .collection('services')
        .orderBy('name')
        .get();
    final otherServices = servicesSnap.docs
        .where((d) => d.id != serviceId)
        .map((d) => {'id': d.id, 'name': (d.data()['name'] as String?) ?? 'Service'})
        .toList();
    if (!mounted || otherServices.isEmpty) return;
    String targetId = otherServices.first['id']!;
    String targetName = otherServices.first['name']!;

    await showDialog3D(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text3D(child: Text('Rediriger l\'invitation', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16))),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: targetId,
                decoration: InputDecoration(
                  labelText: 'Nouveau service',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
                items: otherServices
                    .map((s) => DropdownMenuItem(value: s['id'], child: Text(s['name']!, overflow: TextOverflow.ellipsis)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    final found = otherServices.firstWhere((s) => s['id'] == v);
                    setDialogState(() {
                      targetId = v;
                      targetName = found['name']!;
                    });
                  }
                },
              ),
              const SizedBox(height: 10),
              Field3D(child: TextField(
                controller: reasonCtrl,
                decoration: InputDecoration(
                  labelText: 'Motif de redirection (optionnel)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              )),
            ],
          ),
          actions: [
            TextButton3D(onPressed: () => Navigator.pop(ctx), child: Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey))),
            ElevatedButton3D(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF007560)),
              onPressed: () async {
                await EstablishmentService.redirectServiceInvitation(
                  invitationId: invitationId,
                  fromServiceName: serviceName,
                  newToServiceId: targetId,
                  newToServiceName: targetName,
                  actorUid: widget.userUid,
                  actorName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Soignant',
                  reason: reasonCtrl.text,
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text('Rediriger', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  /// Rendre l'avis spécialisé et refermer l'accès temporaire
  Future<void> _showSubmitOpinionDialog(String episodeId, String patientName) async {
    final opinionCtrl = TextEditingController();
    await showDialog3D(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text3D(child: Text('Rendre avis — $patientName', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16))),
        content: Field3D(child: TextField(
          controller: opinionCtrl,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: 'Avis spécialisé *',
            hintText: 'Conclusion et recommandations pour le service demandeur...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        )),
        actions: [
          TextButton3D(onPressed: () => Navigator.pop(ctx), child: Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey))),
          ElevatedButton3D(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF007560)),
            onPressed: () async {
              if (opinionCtrl.text.trim().isEmpty) return;
              await EstablishmentService.submitConsultingOpinion(
                episodeId: episodeId,
                serviceId: serviceId,
                serviceName: serviceName,
                opinionText: opinionCtrl.text,
                actorUid: widget.userUid,
                actorName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Soignant',
              );
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Avis enregistré et accès temporaire refermé ✓'),
                  backgroundColor: Color(0xFF007560),
                ));
              }
            },
            child: Text('Valider & Fermer accès', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  /// Dialogue de Relève d'équipe (transmission à l'équipe entrante)
  Future<void> _showHandoverDialog(List<String> activeEpisodeIds) async {
    final summaryCtrl = TextEditingController();
    final alertCtrl = TextEditingController();

    await showDialog3D(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.swap_horiz_rounded, color: Color(0xFF007560)),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Relève — $serviceName',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${activeEpisodeIds.length} patient(s) actif(s) seront transmis à l\'équipe entrante.',
                style: GoogleFonts.outfit(fontSize: 12.5, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 12),
              Field3D(child: TextField(
                controller: summaryCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Consignes pour l\'équipe entrante *',
                  hintText: 'État général, soins prévus, examens en attente...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              )),
              const SizedBox(height: 10),
              Field3D(child: TextField(
                controller: alertCtrl,
                decoration: InputDecoration(
                  labelText: 'Alerte critique (optionnel)',
                  hintText: 'Ex: Surveillance tension toutes les heures',
                  prefixIcon: const Icon(Icons.priority_high_rounded, color: Colors.red),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              )),
            ],
          ),
        ),
        actions: [
          TextButton3D(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey)),
          ),
          ElevatedButton3D(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF007560),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              if (summaryCtrl.text.trim().isEmpty) return;
              try {
                await EstablishmentService.ensureNoHeldDossiers(clinicId: clinicId, userUid: widget.userUid);
              } on StateError catch (e) {
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(e.message),
                    backgroundColor: Colors.red.shade700,
                    duration: const Duration(seconds: 6),
                  ));
                }
                return;
              }
              await EstablishmentService.submitShiftHandover(
                clinicId: clinicId,
                clinicName: clinicName,
                serviceId: serviceId,
                serviceName: serviceName,
                outgoingUid: widget.userUid,
                outgoingName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Soignant',
                summaryNote: summaryCtrl.text,
                activeEpisodeIds: activeEpisodeIds,
                criticalAlerts: alertCtrl.text,
              );
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Relève transmise et garde clôturée ✓'),
                  backgroundColor: Color(0xFF007560),
                ));
              }
            },
            child: Text('Transmettre & Quitter', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isOnDuty ? const Color(0xFF007560) : const Color(0xFFDCEEE6),
          width: isOnDuty ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête Établissement + Toggle Garde
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isOnDuty
                  ? const Color(0xFF007560).withValues(alpha: 0.08)
                  : Colors.grey.shade50,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isOnDuty ? const Color(0xFF007560) : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.business_rounded,
                    color: isOnDuty ? Colors.white : Colors.grey.shade700,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        clinicName,
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14.5),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '$serviceName · ${EstablishmentService.getRoleLabel(role)}',
                        style: GoogleFonts.outfit(fontSize: 12, color: const Color(0xFF007560), fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Switch.adaptive(
                      value: isOnDuty,
                      activeColor: const Color(0xFF007560),
                      onChanged: _toggling ? null : _toggleDuty,
                    ),
                    Text(
                      isOnDuty ? 'En garde' : 'Hors garde',
                      style: GoogleFonts.outfit(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: isOnDuty ? const Color(0xFF007560) : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Bouton direct pour ouvrir l'interface dédiée du service selon le rôle
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton3D.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ServiceWorkspacePage(
                        clinicId: clinicId,
                        clinicName: clinicName,
                        serviceId: serviceId,
                        serviceName: serviceName,
                        role: role,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.open_in_new_rounded, size: 16, color: Color(0xFF007560)),
                label: Text(
                  'Ouvrir mon interface : $serviceName',
                  style: GoogleFonts.outfit(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF007560),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF007560)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ),
          ),

          // Contenu actif uniquement lorsque le soignant est EN GARDE
          if (isOnDuty) ...[
            // Dernière note de relève reçue pour ce service
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('shift_handovers')
                  .where('clinic_id', isEqualTo: clinicId)
                  .where('service_id', isEqualTo: serviceId)
                  .snapshots(),
              builder: (context, handSnap) {
                final handDocs = (handSnap.data?.docs ?? []).toList()
                  ..sort((a, b) {
                    final ta = (a.data()['created_at'] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
                    final tb = (b.data()['created_at'] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
                    return tb.compareTo(ta);
                  });
                if (handDocs.isEmpty) return const SizedBox.shrink();
                final h = handDocs.first.data();
                final note = (h['summary_note'] as String?) ?? '';
                final alerts = (h['critical_alerts'] as String?) ?? '';
                final fromName = (h['outgoing_name'] as String?) ?? 'Équipe précédente';
                if (note.isEmpty && alerts.isEmpty) return const SizedBox.shrink();

                return Container(
                  margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.amber.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '📋 Relève de $fromName :',
                        style: GoogleFonts.outfit(fontSize: 11.5, fontWeight: FontWeight.bold, color: Colors.amber.shade900),
                      ),
                      if (note.isNotEmpty)
                        Text(note, style: GoogleFonts.outfit(fontSize: 12, color: Colors.black87)),
                      if (alerts.isNotEmpty)
                        Text('⚠ $alerts',
                            style: GoogleFonts.outfit(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.red.shade700)),
                    ],
                  ),
                );
              },
            ),

            // Invitations inter-services reçues
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('service_invitations')
                  .where('clinic_id', isEqualTo: clinicId)
                  .where('to_service_id', isEqualTo: serviceId)
                  .where('status', isEqualTo: 'pending')
                  .snapshots(),
              builder: (context, invSnap) {
                final invs = invSnap.data?.docs ?? [];
                if (invs.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Demandes reçues (${invs.length})',
                          style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.deepOrange)),
                      const SizedBox(height: 4),
                      ...invs.map((doc) {
                        final d = doc.data();
                        final invType = (d['type'] as String? ?? 'avis').toUpperCase();
                        final fromSvc = (d['from_service_name'] as String?) ?? '';
                        final age = (d['patient_age'] as String?) ?? '';
                        final urgency = (d['urgency'] as String?) ?? 'dans_l_heure';
                        final msg = (d['message'] as String?) ?? '';
                        final scopes = (d['shared_scopes'] as List?)?.cast<String>() ?? [];
                        final expTs = d['expires_at'] as Timestamp?;
                        final expDate = expTs?.toDate();
                        final isExpired = expDate != null && DateTime.now().isAfter(expDate);
                        final urgencyLabel = urgency == 'dans_l_heure'
                            ? 'Dans l\'heure'
                            : (urgency == 'aujourdhui' ? 'Aujourd\'hui' : 'Programmée');

                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isExpired ? Colors.red.shade50 : Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: isExpired ? Colors.red.shade200 : Colors.orange.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '$invType · De : $fromSvc${age.isNotEmpty ? ' ($age)' : ''}',
                                      style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 12.5),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: isExpired ? Colors.red.shade100 : Colors.orange.shade100,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      isExpired ? 'Échéance dépassée' : urgencyLabel,
                                      style: GoogleFonts.outfit(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: isExpired ? Colors.red.shade800 : Colors.deepOrange,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (msg.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    'Motif : ${msg.length > 65 ? '${msg.substring(0, 65)}...' : msg}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.outfit(fontSize: 11.5, color: Colors.black87),
                                  ),
                                ),
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text(
                                  '🔒 Contenu clinique (${scopes.length} élément(s)) visible après acceptation',
                                  style: GoogleFonts.outfit(fontSize: 10.5, color: Colors.grey.shade700, fontStyle: FontStyle.italic),
                                ),
                              ),
                              const SizedBox(height: 8),
                              if (d['requires_patient_consent'] == true &&
                                  d['patient_consent_status'] != 'granted')
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    '⏳ En attente de l\'accord du patient avant ouverture',
                                    style: GoogleFonts.outfit(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.deepOrange,
                                    ),
                                  ),
                                ),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton3D(
                                      onPressed: (d['requires_patient_consent'] == true &&
                                              d['patient_consent_status'] != 'granted')
                                          ? null
                                          : () => EstablishmentService.respondServiceInvitation(
                                                invitationId: doc.id,
                                                accept: true,
                                                responderUid: widget.userUid,
                                                responderName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Soignant',
                                              ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF007560),
                                        padding: const EdgeInsets.symmetric(vertical: 6),
                                      ),
                                      child: Text('Accepter', style: GoogleFonts.outfit(fontSize: 11.5, color: Colors.white, fontWeight: FontWeight.bold)),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  OutlinedButton3D(
                                    onPressed: () => _showRedirectDialog(doc.id),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF007560),
                                      side: BorderSide(color: const Color(0xFFB9DDD2)),
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    ),
                                    child: Text('Rediriger', style: GoogleFonts.outfit(fontSize: 11.5)),
                                  ),
                                  const SizedBox(width: 6),
                                  OutlinedButton3D(
                                    onPressed: () => _showRejectReasonDialog(doc.id),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.redAccent,
                                      side: const BorderSide(color: Colors.redAccent),
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    ),
                                    child: Text('Refuser', style: GoogleFonts.outfit(fontSize: 11.5)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                );
              },
            ),

            // Patients actifs du service (responsable OU consulté pour avis)
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('care_episodes')
                  .where(Filter.and(
                    Filter('clinic_id', isEqualTo: clinicId),
                    Filter('status', isEqualTo: 'active'),
                    Filter.or(
                      Filter('current_service_id', isEqualTo: serviceId),
                      Filter('consulting_service_ids', arrayContains: serviceId),
                    ),
                  ))
                  .snapshots(),
              builder: (context, epSnap) {
                final allActive = epSnap.data?.docs ?? [];
                final episodes = allActive.where((e) {
                  final d = e.data();
                  final isPrimary = (d['current_service_id'] as String?) == serviceId;
                  final consulting = (d['consulting_service_ids'] as List?) ?? [];
                  return isPrimary || consulting.contains(serviceId);
                }).toList();
                final activeIds = episodes
                    .where((e) => (e.data()['current_service_id'] as String?) == serviceId)
                    .map((e) => e.id)
                    .toList();

                return Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Patients du service (${episodes.length})',
                            style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                          Row(
                            children: [
                              TextButton3D.icon(
                                onPressed: _showAdmitPatientDialog,
                                icon: const Icon(Icons.person_add_alt_1, size: 16, color: Color(0xFF007560)),
                                label: Text('Admettre',
                                    style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF007560))),
                              ),
                              TextButton3D.icon(
                                onPressed: () => _showHandoverDialog(activeIds),
                                icon: const Icon(Icons.swap_horiz_rounded, size: 16, color: Colors.deepOrange),
                                label: Text('Relève',
                                    style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.deepOrange)),
                              ),
                            ],
                          ),
                        ],
                      ),
                      if (episodes.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Text(
                            'Aucun patient actuellement ouvert dans ce service.',
                            style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600),
                          ),
                        )
                      else
                        ...episodes.map((epDoc) {
                          final ep = epDoc.data();
                          final pName = (ep['patient_name'] as String?) ?? 'Patient';
                          final pUid = (ep['patient_uid'] as String?) ?? '';
                          final motif = (ep['motif'] as String?) ?? '';
                          final mode = (ep['access_mode'] as String?) ?? 'code';
                          final alerts = (ep['alerts'] as List?) ?? [];

                          return Container(
                            margin: const EdgeInsets.only(top: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF7FAF9),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFDCEEE6)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(pName,
                                          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13.5)),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: mode == 'urgence'
                                            ? Colors.red.withValues(alpha: 0.12)
                                            : const Color(0xFF007560).withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        mode == 'urgence' ? 'Urgence' : 'Accord patient',
                                        style: GoogleFonts.outfit(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: mode == 'urgence' ? Colors.red.shade700 : const Color(0xFF007560),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (motif.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(motif,
                                        style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade700)),
                                  ),
                                if (alerts.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      '⚠ ${alerts.last}',
                                      style: GoogleFonts.outfit(
                                          fontSize: 11.5, color: Colors.red.shade700, fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                EpisodeAttendingPanel(
                                  episodeId: epDoc.id,
                                  episode: ep,
                                  clinicId: clinicId,
                                  serviceId: serviceId,
                                  role: role,
                                  onOpenDossier: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ClinicDMPWidget(
                                        patientUid: pUid,
                                        patientName: pName,
                                        symptoms: motif,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    if ((ep['current_service_id'] as String?) == serviceId &&
                                        EpisodeAttendingPanel.canWorkOn(ep, serviceId, role)) ...[
                                      Expanded(
                                        child: OutlinedButton3D.icon(
                                          onPressed: () => _showInviteServiceDialog(ep, epDoc.id),
                                          icon: const Icon(Icons.send_outlined, size: 15),
                                          label: Text('Inviter', style: GoogleFonts.outfit(fontSize: 11.5)),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: const Color(0xFF007560),
                                            side: BorderSide(color: const Color(0xFFB9DDD2)),
                                            padding: const EdgeInsets.symmetric(vertical: 6),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      IconButton3D(
                                        tooltip: 'Clôturer séjour (Sortie)',
                                        icon: const Icon(Icons.exit_to_app_rounded, color: Colors.grey, size: 20),
                                        onPressed: () async {
                                          final actorName = currentUserDisplayName.isNotEmpty
                                              ? currentUserDisplayName
                                              : 'Soignant';
                                          final bool crRequired =
                                              ep['counter_reference_required'] == true &&
                                              ep['counter_reference_sent'] != true;
                                          if (crRequired) {
                                            await _showCloseWithCounterRefDialog(
                                              episodeId: epDoc.id,
                                              fromClinicName:
                                                  (ep['referred_from_clinic_name'] as String?) ??
                                                      'l\'établissement d\'origine',
                                              actorName: actorName,
                                            );
                                          } else {
                                            await EstablishmentService.closeCareEpisode(
                                              episodeId: epDoc.id,
                                              actorUid: widget.userUid,
                                              actorName: actorName,
                                            );
                                          }
                                        },
                                      ),
                                    ] else
                                      Expanded(
                                        child: ElevatedButton3D.icon(
                                          onPressed: () => _showSubmitOpinionDialog(epDoc.id, pName),
                                          icon: const Icon(Icons.rate_review_outlined, size: 15, color: Colors.white),
                                          label: Text('Rendre avis', style: GoogleFonts.outfit(fontSize: 11.5, color: Colors.white)),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.deepOrange,
                                            padding: const EdgeInsets.symmetric(vertical: 6),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                );
              },
            ),
            // Rappel automatique des lettres de contre-référence en attente d'envoi
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('care_episodes')
                  .where('clinic_id', isEqualTo: clinicId)
                  .where('current_service_id', isEqualTo: serviceId)
                  .where('counter_reference_pending', isEqualTo: true)
                  .snapshots(),
              builder: (context, crSnap) {
                final pendingCr = crSnap.data?.docs ?? [];
                if (pendingCr.isEmpty) return const SizedBox.shrink();
                return Container(
                  margin: const EdgeInsets.only(top: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '📩 Contre-références à envoyer (${pendingCr.length})',
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.bold,
                          fontSize: 12.5,
                          color: Colors.orange.shade900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ...pendingCr.map((d) {
                        final ep = d.data();
                        return Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${ep['patient_name'] ?? 'Patient'} → ${ep['referred_from_clinic_name'] ?? 'Origine'}',
                                style: GoogleFonts.outfit(fontSize: 12),
                              ),
                            ),
                            TextButton3D(
                              onPressed: () => _showCloseWithCounterRefDialog(
                                episodeId: d.id,
                                fromClinicName: (ep['referred_from_clinic_name'] as String?) ?? 'l\'établissement d\'origine',
                                actorName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Soignant',
                                alreadyDischarged: true,
                              ),
                              child: Text('Rédiger', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: const Color(0xFF007560))),
                            ),
                          ],
                        );
                      }),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _showCloseWithCounterRefDialog({
    required String episodeId,
    required String fromClinicName,
    required String actorName,
    bool alreadyDischarged = false,
  }) async {
    final ctrl = TextEditingController();
    await showDialog3D(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text3D(child: Text('Lettre de contre-référence', style: GoogleFonts.outfit(fontWeight: FontWeight.bold))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ce patient a été adressé par $fromClinicName. Rédigez le retour médical pour l\'équipe d\'origine :',
              style: GoogleFonts.outfit(fontSize: 12.5, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 10),
            Field3D(child: TextField(
              controller: ctrl,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Diagnostic retenu, traitement réalisé, suivi recommandé...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            )),
          ],
        ),
        actions: [
          if (!alreadyDischarged)
            TextButton3D(
              onPressed: () async {
                Navigator.pop(ctx);
                await EstablishmentService.closeCareEpisode(
                  episodeId: episodeId,
                  actorUid: widget.userUid,
                  actorName: actorName,
                );
              },
              child: Text('Sortie (envoyer plus tard)', style: GoogleFonts.outfit(color: Colors.orange.shade800)),
            ),
          ElevatedButton3D(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF007560)),
            onPressed: () async {
              final note = ctrl.text.trim();
              if (note.isEmpty) return;
              Navigator.pop(ctx);
              if (alreadyDischarged) {
                await EstablishmentService.submitCounterReference(
                  episodeId: episodeId,
                  actorUid: widget.userUid,
                  actorName: actorName,
                  summary: note,
                );
              } else {
                await EstablishmentService.closeCareEpisode(
                  episodeId: episodeId,
                  actorUid: widget.userUid,
                  actorName: actorName,
                  counterReferenceNote: note,
                );
              }
            },
            child: Text('Envoyer la contre-référence', style: GoogleFonts.outfit(color: Colors.white)),
          ),
        ],
      ),
    );
    Future.delayed(const Duration(seconds: 1), ctrl.dispose); // après la fermeture
  }
}
