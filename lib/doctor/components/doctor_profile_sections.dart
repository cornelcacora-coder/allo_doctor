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
          ],
        );
      },
    );
  }
}
