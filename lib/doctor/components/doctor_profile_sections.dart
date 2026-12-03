import 'package:cloud_firestore/cloud_firestore.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/flutter_flow/app_i18n.dart';
import '/flutter_flow/flutter_flow_theme.dart';

class DoctorProfileSectionsWidget extends StatefulWidget {
  const DoctorProfileSectionsWidget({super.key});

  @override
  State<DoctorProfileSectionsWidget> createState() =>
      _DoctorProfileSectionsWidgetState();
}

class _DoctorProfileSectionsWidgetState
    extends State<DoctorProfileSectionsWidget> {
  String _doctorServiceTab = 'services';

  Future<void> _setAvailability(bool available,
      {String? reason, String? returnTime}) async {
    final uid = currentUserUid;
    if (uid.isEmpty) return;

    final updatePayload = <String, dynamic>{
      'is_available': available,
      'unavailability_reason': available ? null : (reason ?? ''),
      'available_at': available ? null : (returnTime ?? ''),
      'updated_at': FieldValue.serverTimestamp(),
    };

    if (!available) {
      updatePayload['unavailable_since'] = FieldValue.serverTimestamp();
    }

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set(updatePayload, SetOptions(merge: true));
      await FirebaseFirestore.instance
          .collection('practitioners')
          .doc(uid)
          .set(updatePayload, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              available
                  ? 'Vous êtes de nouveau visible et disponible pour les patients.'
                  : 'Statut mis à jour : Indisponible ($reason).',
            ),
            backgroundColor:
                available ? const Color(0xFF00A884) : const Color(0xFFE53935),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la mise à jour : $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _showUnavailabilityDialog(BuildContext context) async {
    final reasonController = TextEditingController();
    final returnTimeController = TextEditingController();
    String selectedReason = 'En consultation';
    reasonController.text = selectedReason;

    final reasonsList = [
      'En consultation',
      'Congé / Repos',
      'Urgence chirurgicale',
      'En déplacement',
      'Autre',
    ];

    final timesList = [
      'Dans 1 heure',
      'Dans 2 heures',
      'Cet après-midi (14h00)',
      'Demain matin (08h00)',
      'Lundi prochain',
    ];

    await showModalBottomSheet3D(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          decoration: BoxDecoration(
            color: FlutterFlowTheme.of(ctx).secondaryBackground,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24.0)),
          ),
          padding: EdgeInsets.only(
            left: 20.0,
            right: 20.0,
            top: 20.0,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20.0,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEBEE),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.event_busy_rounded,
                          color: Color(0xFFE53935), size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Définir votre indisponibilité',
                            style: GoogleFonts.outfit(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'Informez vos patients de votre absence et heure de retour.',
                            style: GoogleFonts.outfit(
                                fontSize: 12, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  'Motif de l\'indisponibilité',
                  style: GoogleFonts.outfit(
                      fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: reasonsList.map((r) {
                    final isSel = selectedReason == r;
                    return ChoiceChip(
                      label: Text(
                        r,
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          color: isSel ? Colors.white : Colors.black87,
                          fontWeight:
                              isSel ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      selected: isSel,
                      selectedColor: const Color(0xFFE53935),
                      backgroundColor: Colors.grey.shade100,
                      onSelected: (_) {
                        setModalState(() {
                          selectedReason = r;
                          reasonController.text = r;
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Field3D(child: TextField(
                  controller: reasonController,
                  decoration: InputDecoration(
                    labelText: 'Préciser le motif',
                    labelStyle: GoogleFonts.outfit(fontSize: 12),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                )),
                const SizedBox(height: 20),
                Text(
                  'Moment où vous redeviendrez disponible',
                  style: GoogleFonts.outfit(
                      fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: timesList.map((t) {
                    final isSel = returnTimeController.text == t;
                    return ChoiceChip(
                      label: Text(
                        t,
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          color: isSel ? Colors.white : Colors.black87,
                          fontWeight:
                              isSel ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      selected: isSel,
                      selectedColor: const Color(0xFF007560),
                      backgroundColor: Colors.grey.shade100,
                      onSelected: (_) {
                        setModalState(() {
                          returnTimeController.text = t;
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Field3D(child: TextField(
                  controller: returnTimeController,
                  decoration: InputDecoration(
                    labelText: 'Date / Heure de retour prévue',
                    hintText: 'Ex: Demain à 14h00',
                    suffixIcon: IconButton3D(
                      icon: const Icon(Icons.calendar_today_rounded, size: 20),
                      onPressed: () async {
                        final pickedDate = await showDatePicker(
                          context: ctx,
                          initialDate: DateTime.now(),
                          firstDate: DateTime.now(),
                          lastDate:
                              DateTime.now().add(const Duration(days: 365)),
                        );
                        if (pickedDate != null && ctx.mounted) {
                          final pickedTime = await showTimePicker(
                            context: ctx,
                            initialTime: const TimeOfDay(hour: 8, minute: 0),
                          );
                          final timeStr = pickedTime != null && ctx.mounted
                              ? ' à ${pickedTime.format(ctx)}'
                              : '';
                          setModalState(() {
                            returnTimeController.text =
                                '${pickedDate.day.toString().padLeft(2, '0')}/${pickedDate.month.toString().padLeft(2, '0')}/${pickedDate.year}$timeStr';
                          });
                        }
                      },
                    ),
                    labelStyle: GoogleFonts.outfit(fontSize: 12),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                )),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton3D(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text(
                          AppI18n.instance.t('cancel'),
                          style: GoogleFonts.outfit(
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton3D(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          final reason = reasonController.text.trim().isNotEmpty
                              ? reasonController.text.trim()
                              : 'Non spécifié';
                          final returnTime =
                              returnTimeController.text.trim().isNotEmpty
                                  ? returnTimeController.text.trim()
                                  : 'Non précisé';
                          await _setAvailability(false,
                              reason: reason, returnTime: returnTime);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE53935),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text(
                          'Confirmer indisponible',
                          style: GoogleFonts.outfit(
                              fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    Future.delayed(const Duration(seconds: 1), reasonController.dispose); // après la fermeture
    Future.delayed(const Duration(seconds: 1), returnTimeController.dispose); // après la fermeture
  }

  Future<void> _showAddDoctorPrestationDialog(
      BuildContext context, Map<String, dynamic>? doctorData) async {
    final titleCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final durationCtrl = TextEditingController(text: '30 min');
    final descCtrl = TextEditingController();
    String prestationType =
        _doctorServiceTab == 'examens' ? 'examen' : 'service';

    await showDialog3D(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Color(0xFFE8F7F2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.post_add_rounded,
                    color: Color(0xFF0F8A7E), size: 22),
              ),
              const SizedBox(width: 10),
              Text(
                'Nouvelle Prestation',
                style: GoogleFonts.outfit(
                    fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: Text('🩺 Service / Soin',
                            style: GoogleFonts.outfit(
                                fontWeight: FontWeight.w600, fontSize: 12)),
                        selected: prestationType == 'service',
                        selectedColor: const Color(0xFFE8F7F2),
                        onSelected: (val) {
                          if (val) {
                            setDialogState(() => prestationType = 'service');
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: Text('🔬 Examen',
                            style: GoogleFonts.outfit(
                                fontWeight: FontWeight.w600, fontSize: 12)),
                        selected: prestationType == 'examen',
                        selectedColor: const Color(0xFFE8F7F2),
                        onSelected: (val) {
                          if (val) {
                            setDialogState(() => prestationType = 'examen');
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Field3D(child: TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: prestationType == 'service'
                        ? 'Nom du service / soin *'
                        : 'Nom de l\'examen *',
                    hintText: prestationType == 'service'
                        ? 'ex: Consultation générale, Pansement'
                        : 'ex: ECG, Échographie, Bilan sanguin',
                    prefixIcon: Icon(prestationType == 'service'
                        ? Icons.medical_services_outlined
                        : Icons.biotech_rounded),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                )),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Field3D(child: TextField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Tarif (FCFA) *',
                          hintText: '15000',
                          prefixIcon: const Icon(Icons.payments_outlined),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      )),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Field3D(child: TextField(
                        controller: durationCtrl,
                        decoration: InputDecoration(
                          labelText: 'Durée',
                          hintText: '30 min',
                          prefixIcon: const Icon(Icons.timer_outlined),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      )),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Field3D(child: TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Description (optionnel)',
                    hintText: 'Précisions, préparation requise...',
                    prefixIcon: const Icon(Icons.notes_rounded),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                )),
              ],
            ),
          ),
          actions: [
            TextButton3D(
              onPressed: () => Navigator.pop(ctx),
              child: Text(AppI18n.instance.t('cancel'),
                  style: GoogleFonts.outfit(color: Colors.grey)),
            ),
            ElevatedButton3D(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F8A7E),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              ),
              onPressed: () async {
                final title = titleCtrl.text.trim();
                final rawPrice = priceCtrl.text.trim();
                if (title.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text(
                            'Veuillez renseigner le nom de la prestation.')),
                  );
                  return;
                }
                final formattedPrice = rawPrice.isNotEmpty
                    ? (rawPrice.contains('FCFA') ? rawPrice : '$rawPrice FCFA')
                    : 'Sur devis';

                final docUid = currentUserUid.isNotEmpty
                    ? currentUserUid
                    : (doctorData?['id'] ?? '').toString();
                final docName = currentUserDisplayName.isNotEmpty
                    ? currentUserDisplayName
                    : (doctorData?['display_name'] ??
                            doctorData?['name'] ??
                            'Médecin')
                        .toString();
                final clinicId = (doctorData?['clinic_uid'] ??
                        doctorData?['clinic_id'] ??
                        doctorData?['clinicId'] ??
                        '')
                    .toString();
                final clinicName = (doctorData?['clinic_name'] ?? '').toString();

                final prestationData = {
                  'title': title,
                  'type': prestationType,
                  'price': formattedPrice,
                  'duration': durationCtrl.text.trim().isNotEmpty
                      ? durationCtrl.text.trim()
                      : '30 min',
                  'desc': descCtrl.text.trim(),
                  'doctor_id': docUid,
                  'doctor_name': docName,
                  'clinic_uid': clinicId,
                  'clinic_name': clinicName,
                  'created_at': FieldValue.serverTimestamp(),
                };

                await FirebaseFirestore.instance
                    .collection('prestations')
                    .add(prestationData);

                if (clinicId.isNotEmpty) {
                  await FirebaseFirestore.instance
                      .collection('clinics')
                      .doc(clinicId)
                      .collection('prestations')
                      .add(prestationData);
                }

                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text('$title enregistré avec succès ✓'),
                    backgroundColor: const Color(0xFF00A884),
                  ));
                }
              },
              child: Text(
                AppI18n.instance.t('save'),
                style: GoogleFonts.outfit(
                    color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
    Future.delayed(const Duration(seconds: 1), titleCtrl.dispose); // après la fermeture
    Future.delayed(const Duration(seconds: 1), priceCtrl.dispose); // après la fermeture
    Future.delayed(const Duration(seconds: 1), durationCtrl.dispose); // après la fermeture
    Future.delayed(const Duration(seconds: 1), descCtrl.dispose); // après la fermeture
  }

  Future<void> _showEditDoctorPrestationDialog(
      BuildContext context, Map<String, dynamic> item) async {
    final titleCtrl = TextEditingController(
        text: (item['title'] ?? item['name'] ?? '').toString());
    final rawP =
        (item['price'] ?? '').toString().replaceAll('FCFA', '').trim();
    final priceCtrl =
        TextEditingController(text: rawP == 'Sur devis' ? '' : rawP);
    final durationCtrl =
        TextEditingController(text: (item['duration'] ?? '30 min').toString());
    final descCtrl = TextEditingController(
        text: (item['desc'] ?? item['description'] ?? '').toString());
    String prestationType =
        (item['type'] ?? 'service').toString().toLowerCase();
    if (prestationType != 'examen' && prestationType != 'service') {
      prestationType = 'service';
    }

    final docId = (item['id'] ?? '').toString();

    await showDialog3D(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Color(0xFFE8F7F2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.edit_note_rounded,
                    color: Color(0xFF0F8A7E), size: 22),
              ),
              const SizedBox(width: 10),
              Text(
                'Modifier Prestation',
                style: GoogleFonts.outfit(
                    fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: Text('🩺 Service',
                            style: GoogleFonts.outfit(
                                fontWeight: FontWeight.w600, fontSize: 12)),
                        selected: prestationType == 'service',
                        selectedColor: const Color(0xFFE8F7F2),
                        onSelected: (val) {
                          if (val) {
                            setDialogState(() => prestationType = 'service');
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: Text('🔬 Examen',
                            style: GoogleFonts.outfit(
                                fontWeight: FontWeight.w600, fontSize: 12)),
                        selected: prestationType == 'examen',
                        selectedColor: const Color(0xFFE8F7F2),
                        onSelected: (val) {
                          if (val) {
                            setDialogState(() => prestationType = 'examen');
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Field3D(child: TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: 'Nom *',
                    prefixIcon: Icon(prestationType == 'service'
                        ? Icons.medical_services_outlined
                        : Icons.biotech_rounded),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                )),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Field3D(child: TextField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Tarif (FCFA)',
                          prefixIcon: const Icon(Icons.payments_outlined),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      )),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Field3D(child: TextField(
                        controller: durationCtrl,
                        decoration: InputDecoration(
                          labelText: 'Durée',
                          prefixIcon: const Icon(Icons.timer_outlined),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      )),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Field3D(child: TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Description',
                    prefixIcon: const Icon(Icons.notes_rounded),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                )),
              ],
            ),
          ),
          actions: [
            TextButton3D(
              onPressed: () => Navigator.pop(ctx),
              child: Text(AppI18n.instance.t('cancel'),
                  style: GoogleFonts.outfit(color: Colors.grey)),
            ),
            ElevatedButton3D(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F8A7E),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              ),
              onPressed: () async {
                final title = titleCtrl.text.trim();
                final rawPrice = priceCtrl.text.trim();
                if (title.isEmpty) return;

                final formattedPrice = rawPrice.isNotEmpty
                    ? (rawPrice.contains('FCFA') ? rawPrice : '$rawPrice FCFA')
                    : 'Sur devis';

                if (docId.isNotEmpty) {
                  await FirebaseFirestore.instance
                      .collection('prestations')
                      .doc(docId)
                      .update({
                    'title': title,
                    'type': prestationType,
                    'price': formattedPrice,
                    'duration': durationCtrl.text.trim(),
                    'desc': descCtrl.text.trim(),
                    'updated_at': FieldValue.serverTimestamp(),
                  });
                }

                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text('$title modifié ✓'),
                    backgroundColor: const Color(0xFF00A884),
                  ));
                }
              },
              child: Text(
                AppI18n.instance.t('save'),
                style: GoogleFonts.outfit(
                    color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
    Future.delayed(const Duration(seconds: 1), titleCtrl.dispose); // après la fermeture
    priceCtrl.dispose();
    durationCtrl.dispose();
    Future.delayed(const Duration(seconds: 1), descCtrl.dispose); // après la fermeture
  }

  Future<void> _deleteDoctorPrestation(
      BuildContext context, String docId, String title) async {
    final confirm = await showDialog3D<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text3D(child: Text('Supprimer $title ?',
            style: GoogleFonts.outfit(fontWeight: FontWeight.bold))),
        content: const Text(
            'Cette prestation ne sera plus visible par les patients.'),
        actions: [
          TextButton3D(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppI18n.instance.t('cancel'),
                style: GoogleFonts.outfit(color: Colors.grey)),
          ),
          ElevatedButton3D(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Supprimer',
                style: GoogleFonts.outfit(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true && docId.isNotEmpty) {
      await FirebaseFirestore.instance
          .collection('prestations')
          .doc(docId)
          .delete();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('$title supprimé.'),
          backgroundColor: Colors.red.shade700,
        ));
      }
    }
  }

  Widget _buildAvailabilityCard(
      BuildContext context, Map<String, dynamic>? data) {
    final isAvailable = (data?['is_available'] as bool?) ?? true;
    final reason = (data?['unavailability_reason'] as String?) ?? '';
    final availableAt = (data?['available_at'] as String?) ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: FlutterFlowTheme.of(context).secondaryBackground,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(
            color: isAvailable
                ? FlutterFlowTheme.of(context).alternate
                : const Color(0xFFE53935).withValues(alpha: 0.4),
            width: isAvailable ? 1.0 : 1.5,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8.0),
                        decoration: BoxDecoration(
                          color: isAvailable
                              ? const Color(0xFFE8F5E9)
                              : const Color(0xFFFFEBEE),
                          borderRadius: BorderRadius.circular(10.0),
                        ),
                        child: Icon(
                          isAvailable
                              ? Icons.event_available_rounded
                              : Icons.event_busy_rounded,
                          color: isAvailable
                              ? const Color(0xFF00A884)
                              : const Color(0xFFE53935),
                          size: 24.0,
                        ),
                      ),
                      const SizedBox(width: 12.0),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppI18n.instance.t('doc_avail_title'),
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.bold,
                              fontSize: 14.0,
                              color: FlutterFlowTheme.of(context).primaryText,
                            ),
                          ),
                          Text(
                            isAvailable
                                ? AppI18n.instance.t('doc_avail_yes')
                                : AppI18n.instance.t('doc_avail_no'),
                            style: GoogleFonts.outfit(
                              color: isAvailable
                                  ? const Color(0xFF00A884)
                                  : const Color(0xFFE53935),
                              fontWeight: FontWeight.w600,
                              fontSize: 11.0,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Switch.adaptive(
                    value: isAvailable,
                    onChanged: (newValue) async {
                      if (!newValue) {
                        await _showUnavailabilityDialog(context);
                      } else {
                        await _setAvailability(true);
                      }
                    },
                    activeColor: const Color(0xFF00A884),
                    activeTrackColor: const Color(0x3319BF82),
                    inactiveTrackColor: const Color(0xFFFFCDD2),
                    inactiveThumbColor: const Color(0xFFE53935),
                  ),
                ],
              ),
              if (!isAvailable) ...[
                const SizedBox(height: 12.0),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12.0),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(10.0),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (reason.isNotEmpty)
                        Row(
                          children: [
                            Icon(Icons.info_outline,
                                size: 16.0, color: Colors.orange.shade900),
                            const SizedBox(width: 6.0),
                            Expanded(
                              child: Text(
                                '${AppI18n.instance.t('doc_reason_prefix')}$reason',
                                style: GoogleFonts.outfit(
                                  fontSize: 12.0,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.orange.shade900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      if (availableAt.isNotEmpty) ...[
                        const SizedBox(height: 4.0),
                        Row(
                          children: [
                            const Icon(Icons.schedule,
                                size: 16.0, color: Color(0xFF007560)),
                            const SizedBox(width: 6.0),
                            Expanded(
                              child: Text(
                                '${AppI18n.instance.t('doc_resume_prefix')}$availableAt',
                                style: GoogleFonts.outfit(
                                  fontSize: 12.0,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF007560),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8.0),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton3D(
                            onPressed: () => _showUnavailabilityDialog(context),
                            child: Text(
                              AppI18n.instance.t('doc_edit_reason'),
                              style: GoogleFonts.outfit(
                                fontSize: 11.0,
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8.0),
                          ElevatedButton3D(
                            onPressed: () => _setAvailability(true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF00A884),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12.0, vertical: 6.0),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8.0)),
                            ),
                            child: Text(
                              AppI18n.instance.t('doc_back_available'),
                              style: GoogleFonts.outfit(
                                fontSize: 11.0,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildServicesExamsCard(
      BuildContext context, Map<String, dynamic>? data) {
    final clinicId = (data?['clinic_uid'] ??
            data?['clinic_id'] ??
            data?['clinicId'] ??
            '')
        .toString();
    final docUid = currentUserUid;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('prestations').snapshots(),
      builder: (context, snapshot) {
        final List<Map<String, dynamic>> prestations = [];
        if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
          for (final doc in snapshot.data!.docs) {
            final pData = doc.data();
            final pDocId = (pData['doctor_id'] ??
                    pData['doctorId'] ??
                    pData['practitioner_id'] ??
                    '')
                .toString();
            final pClinicId = (pData['clinic_uid'] ??
                    pData['clinic_id'] ??
                    pData['clinicId'] ??
                    '')
                .toString();

            bool matches = false;
            if (docUid.isNotEmpty && pDocId == docUid) {
              matches = true;
            } else if (clinicId.isNotEmpty &&
                pClinicId == clinicId &&
                (pDocId.isEmpty || pDocId == 'all' || pDocId == docUid)) {
              matches = true;
            }

            if (matches) {
              prestations.add({'id': doc.id, ...pData});
            }
          }
        }

        final isServices = _doctorServiceTab == 'services';
        final services = prestations.where((p) {
          final t = (p['type'] ?? 'service').toString().toLowerCase();
          return t == 'service' || t == 'consultation' || !t.contains('exam');
        }).toList();

        final examens = prestations.where((p) {
          final t = (p['type'] ?? '').toString().toLowerCase();
          return t == 'examen' || t == 'exam' || t.contains('exam');
        }).toList();

        final currentList = isServices ? services : examens;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: FlutterFlowTheme.of(context).secondaryBackground,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(
                  color: FlutterFlowTheme.of(context).alternate, width: 1.0),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F7F2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.medical_services_rounded,
                            color: Color(0xFF0F8A7E),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          AppI18n.instance.t('doc_services_exams'),
                          style: GoogleFonts.outfit(
                            fontSize: 15.0,
                            fontWeight: FontWeight.bold,
                            color: FlutterFlowTheme.of(context).primaryText,
                          ),
                        ),
                      ],
                    ),
                    InkWell(
                      onTap: () =>
                          _showAddDoctorPrestationDialog(context, data),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color:
                              const Color(0xFF0F8A7E).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.add_rounded,
                                size: 16, color: Color(0xFF0F8A7E)),
                            const SizedBox(width: 4),
                            Text(
                              AppI18n.instance.t('add_btn'),
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF0F8A7E),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(3.0),
                  decoration: BoxDecoration(
                    color: FlutterFlowTheme.of(context).primaryBackground,
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () =>
                              setState(() => _doctorServiceTab = 'services'),
                          borderRadius: BorderRadius.circular(9.0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            decoration: BoxDecoration(
                              color: isServices
                                  ? FlutterFlowTheme.of(context)
                                      .secondaryBackground
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(9.0),
                              boxShadow: isServices
                                  ? [
                                      BoxShadow(
                                        color: Colors.black
                                            .withValues(alpha: 0.08),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Center(
                              child: Text(
                                '🩺 ${AppI18n.instance.t('doc_services_label')} (${services.length})',
                                style: GoogleFonts.outfit(
                                  fontSize: 12.5,
                                  fontWeight: isServices
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: isServices
                                      ? const Color(0xFF0F8A7E)
                                      : FlutterFlowTheme.of(context)
                                          .secondaryText,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: () =>
                              setState(() => _doctorServiceTab = 'examens'),
                          borderRadius: BorderRadius.circular(9.0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            decoration: BoxDecoration(
                              color: !isServices
                                  ? FlutterFlowTheme.of(context)
                                      .secondaryBackground
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(9.0),
                              boxShadow: !isServices
                                  ? [
                                      BoxShadow(
                                        color: Colors.black
                                            .withValues(alpha: 0.08),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Center(
                              child: Text(
                                '🔬 ${AppI18n.instance.t('doc_exams_label')} (${examens.length})',
                                style: GoogleFonts.outfit(
                                  fontSize: 12.5,
                                  fontWeight: !isServices
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: !isServices
                                      ? const Color(0xFF0F8A7E)
                                      : FlutterFlowTheme.of(context)
                                          .secondaryText,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (currentList.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        vertical: 20, horizontal: 16),
                    decoration: BoxDecoration(
                      color: FlutterFlowTheme.of(context).primaryBackground,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: FlutterFlowTheme.of(context).alternate),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          isServices
                              ? Icons.medical_services_outlined
                              : Icons.biotech_outlined,
                          size: 32,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isServices
                              ? AppI18n.instance.t('doc_no_service')
                              : AppI18n.instance.t('doc_no_exam'),
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: FlutterFlowTheme.of(context).primaryText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppI18n.instance.t('doc_prestations_appear'),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            fontSize: 11.5,
                            color: FlutterFlowTheme.of(context).secondaryText,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton3D.icon(
                          icon: const Icon(Icons.add_rounded,
                              size: 16, color: Colors.white),
                          label: Text(
                            isServices
                                ? AppI18n.instance.t('doc_add_service')
                                : AppI18n.instance.t('doc_add_exam'),
                            style: GoogleFonts.outfit(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0F8A7E),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: () =>
                              _showAddDoctorPrestationDialog(context, data),
                        ),
                      ],
                    ),
                  )
                else
                  ...currentList.map((item) {
                    final title = (item['title'] ?? item['name'] ?? 'Prestation')
                        .toString();
                    final desc =
                        (item['desc'] ?? item['description'] ?? '').toString();
                    final price = (item['price'] ?? 'Sur devis').toString();
                    final color = isServices
                        ? const Color(0xFF00A884)
                        : const Color(0xFF0F8A7E);
                    final iconData = isServices
                        ? Icons.medical_services_rounded
                        : Icons.biotech_rounded;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: FlutterFlowTheme.of(context).primaryBackground,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: FlutterFlowTheme.of(context).alternate),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(iconData, color: color, size: 20),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: GoogleFonts.outfit(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: FlutterFlowTheme.of(context)
                                        .primaryText,
                                  ),
                                ),
                                if (desc.isNotEmpty)
                                  Text(
                                    desc,
                                    style: GoogleFonts.outfit(
                                      fontSize: 11,
                                      color: FlutterFlowTheme.of(context)
                                          .secondaryText,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                price.contains('FCFA') ? price : '$price FCFA',
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF00A884),
                                ),
                              ),
                              Container(
                                margin: const EdgeInsets.only(top: 2),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE8F7F2),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  AppI18n.instance.t('doc_active'),
                                  style: GoogleFonts.outfit(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF0F8A7E),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 8),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InkWell(
                                onTap: () => _showEditDoctorPrestationDialog(
                                    context, item),
                                child: const Padding(
                                  padding: EdgeInsets.all(4.0),
                                  child: Icon(Icons.edit_outlined,
                                      size: 17, color: Color(0xFF0F8A7E)),
                                ),
                              ),
                              const SizedBox(width: 4),
                              InkWell(
                                onTap: () => _deleteDoctorPrestation(context,
                                    (item['id'] ?? '').toString(), title),
                                child: Padding(
                                  padding: const EdgeInsets.all(4.0),
                                  child: Icon(Icons.delete_outline_rounded,
                                      size: 17, color: Colors.red.shade400),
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
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (currentUserUid.isEmpty) return const SizedBox.shrink();
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserUid)
          .snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildAvailabilityCard(context, data),
            _buildServicesExamsCard(context, data),
          ],
        );
      },
    );
  }
}
