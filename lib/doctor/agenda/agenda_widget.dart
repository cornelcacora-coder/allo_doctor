import '/components/nav_bar_doctor_widget.dart';
import '/doctor/teleconsultation/teleconsultation_widget.dart';
import '/backend/slot_counter_service.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/components/header_waves_background.dart';
import '/components/agenda_card_widget.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/flutter_flow/app_i18n.dart';
import '/backend/backend.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/notification_service.dart';
import 'dart:ui';
import '/index.dart';
import '/auth/role_guard.dart';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'agenda_model.dart';
export 'agenda_model.dart';

class AgendaWidget extends StatefulWidget {
  const AgendaWidget({super.key});

  static String routeName = 'Agenda';
  static String routePath = '/agenda';

  @override
  State<AgendaWidget> createState() => _AgendaWidgetState();
}

class _AgendaWidgetState extends State<AgendaWidget>
    with TickerProviderStateMixin {
  late AgendaModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  Stream<List<AppointmentsRecord>>? _allAppointmentsStream;
  String? _lastLoadedUid;
  String _agendaSearchQuery = '';
  final _agendaSearchController = TextEditingController();
  String _selectedPeriod = 'tous'; // 'semaine', 'mois', 'annee', 'tous'
  String _selectedStatusFilter = 'pending'; // 'pending','confirmed','rescheduled','refused','avenir'

  // Essaie de parser la date depuis le champ texte `day` (ex: "26/11/2026", "2026-11-26", "26/11/2026 • 13:35")
  DateTime? _parseApptDate(AppointmentsRecord a) {
    if (a.dateTime != null) return a.dateTime;
    final raw = a.day.trim();
    if (raw.isNotEmpty) {
      // 1. Regex pour DD/MM/YYYY ou D/M/YYYY
      final matchFr = RegExp(r'(\d{1,2})/(\d{1,2})/(\d{4})').firstMatch(raw);
      if (matchFr != null) {
        final d = int.tryParse(matchFr.group(1)!);
        final m = int.tryParse(matchFr.group(2)!);
        final y = int.tryParse(matchFr.group(3)!);
        if (d != null && m != null && y != null) {
          return DateTime(y, m, d);
        }
      }
      // 2. Regex pour YYYY-MM-DD
      final matchIso = RegExp(r'(\d{4})-(\d{1,2})-(\d{1,2})').firstMatch(raw);
      if (matchIso != null) {
        final y = int.tryParse(matchIso.group(1)!);
        final m = int.tryParse(matchIso.group(2)!);
        final d = int.tryParse(matchIso.group(3)!);
        if (y != null && m != null && d != null) {
          return DateTime(y, m, d);
        }
      }
    }
    return a.createdAt;
  }

  void _initStreams() {
    final uid = currentUserUid;
    if (uid.isNotEmpty && uid != _lastLoadedUid) {
      _lastLoadedUid = uid;
      // Un seul stream pour TOUS les rendez-vous
      _allAppointmentsStream = queryAppointmentsRecord(
        queryBuilder: (q) => q.where(Filter.or(Filter('doctor_id', isEqualTo: uid), Filter('doctor_uid', isEqualTo: uid))),
        limit: 200,
      );
    } else if (uid.isEmpty) {
      _lastLoadedUid = null;
      _allAppointmentsStream = null;
    }
  }

  bool _matchesPeriod(AppointmentsRecord a) {
    if (_selectedPeriod == 'tous') return true;
    final now = DateTime.now();
    final aptDate = _parseApptDate(a);
    if (aptDate == null) return true;
    final aptDay = DateTime(aptDate.year, aptDate.month, aptDate.day);
    if (_selectedPeriod == 'semaine') {
      final startOfWeek = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
      final endOfWeek = startOfWeek.add(const Duration(days: 7));
      return (aptDay.isAfter(startOfWeek.subtract(const Duration(seconds: 1))) || aptDay.isAtSameMomentAs(startOfWeek)) &&
          aptDay.isBefore(endOfWeek);
    } else if (_selectedPeriod == 'mois') {
      return aptDate.year == now.year && aptDate.month == now.month;
    } else if (_selectedPeriod == 'annee') {
      return aptDate.year == now.year;
    }
    return true;
  }

  Widget _buildPeriodSelector() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
      child: Container(
        padding: const EdgeInsets.all(4.0),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F3),
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: const Color(0xFFE5ECE8)),
        ),
        child: Row(
          children: [
            _buildPeriodButton('semaine', AppI18n.instance.t('doc_period_week')),
            _buildPeriodButton('mois', AppI18n.instance.t('doc_period_month')),
            _buildPeriodButton('annee', AppI18n.instance.t('doc_period_year')),
            _buildPeriodButton('tous', AppI18n.instance.t('doc_period_all')),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodButton(String periodKey, String label) {
    final isSelected = _selectedPeriod == periodKey;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedPeriod = periodKey),
        borderRadius: BorderRadius.circular(9.0),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(9.0),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [],
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 12.0,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? const Color(0xFF0F8A7E) : Colors.grey[700],
              ),
            ),
          ),
        ),
      ),
    );
  }

  
  /// Fin de consultation : enregistre le montant réellement encaissé (base des revenus).
  Future<void> _completeAppointment(BuildContext context, AppointmentsRecord appt) async {
    final d = appt.snapshotData;
    // Rendez-vous d'établissement : l'encaissement est saisi par la caisse, pas par le médecin.
    if ((d['clinic_id'] ?? d['clinic_uid'] ?? '').toString().isNotEmpty) {
      await appt.reference.update({
        'status': 'completed',
        'completed_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Consultation terminée. L\'encaissement sera saisi par la caisse de l\'établissement.'),
          backgroundColor: Color(0xFF00A884),
        ));
      }
      return;
    }
    final due =(d['remaining_amount'] ?? d['total_price'] ?? '').toString().replaceAll(RegExp(r'[^0-9]'), '');
    final amountCtrl = TextEditingController(text: due);
    final amount = await showDialog3D<int>(
      context: context,
      builder: (dCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text3D(child: Text('Consultation terminée', style: GoogleFonts.outfit(fontWeight: FontWeight.bold))),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Montant réellement encaissé pour ${appt.patientName.isNotEmpty ? appt.patientName : "ce patient"} :',
              style: GoogleFonts.outfit(fontSize: 13)),
          const SizedBox(height: 10),
          Field3D(child: TextField(
            controller: amountCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              suffixText: 'FCFA',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
          )),
        ]),
        actions: [
          TextButton3D(onPressed: () => Navigator.pop(dCtx), child: const Text('Annuler')),
          ElevatedButton3D(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF007560), foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(dCtx, int.tryParse(amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0),
            child: const Text('Valider'),
          ),
        ],
      ),
    );
    Future.delayed(const Duration(seconds: 1), amountCtrl.dispose); // après la fermeture
    if (amount == null) return;
    await appt.reference.update({
      'status': 'completed',
      'amount_paid': amount,
      'payment_status': amount > 0 ? 'paid' : (d['payment_status'] ?? 'to_pay_on_site'),
      'paid_at': FieldValue.serverTimestamp(),
      'completed_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    });
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Consultation terminée — $amount FCFA encaissés ✓'),
        backgroundColor: const Color(0xFF007560),
      ));
    }
  }

  Future<void> _rescheduleAppointment(BuildContext context, AppointmentsRecord appt) async {
    // Vraie date choisie dans le calendrier.
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 180)),
    );
    if (picked == null || !context.mounted) return;
    const jours = ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche'];
    final newDate = DateTime(picked.year, picked.month, picked.day);
    final dayLabel = '${jours[newDate.weekday - 1]} ${newDate.day.toString().padLeft(2, '0')}/${newDate.month.toString().padLeft(2, '0')}/${newDate.year}';
    final dayController = TextEditingController(text: dayLabel);
    final timeController = TextEditingController(text: appt.timeSlot.isNotEmpty ? appt.timeSlot : '10h00 - 10h30');
    final noteController = TextEditingController();

    await showDialog3D(
      context: context,
      builder: (dCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.schedule_send_rounded, color: Color(0xFFE67E22)),
            SizedBox(width: 8),
            Text(AppI18n.instance.t('doc_reschedule_title'), style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Patient : ${appt.patientName.isNotEmpty ? appt.patientName : "Patient"}',
                style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.bold, color: FlutterFlowTheme.of(context).primaryText),
              ),
              SizedBox(height: 14),
              Field3D(child: TextField(
                controller: dayController,
                readOnly: true,
                decoration: InputDecoration(
                  labelText: AppI18n.instance.t('doc_new_date_hint'),
                  prefixIcon: Icon(Icons.calendar_today_outlined),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              )),
              SizedBox(height: 12),
              Field3D(child: TextField(
                controller: timeController,
                decoration: InputDecoration(
                  labelText: AppI18n.instance.t('doc_new_slot_hint'),
                  prefixIcon: Icon(Icons.schedule),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              )),
              SizedBox(height: 12),
              Field3D(child: TextField(
                controller: noteController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: AppI18n.instance.t('doc_reschedule_reason_hint'),
                  prefixIcon: Icon(Icons.info_outline),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              )),
            ],
          ),
        ),
        actions: [
          TextButton3D(
            onPressed: () => Navigator.pop(dCtx),
            child: Text(AppI18n.instance.t('cancel'), style: TextStyle(color: Colors.grey.shade700)),
          ),
          ElevatedButton3D(
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFFE67E22),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              final newDay  = dayController.text.trim();
              final newSlot = timeController.text.trim();
              final note    = noteController.text.trim();
              if (newSlot.isEmpty) return;
              final d = appt.snapshotData;
              final clinicId = (d['clinic_id'] ?? d['clinic_uid'] ?? '').toString();
              final owner = clinicId.isNotEmpty ? '${clinicId}_${d['service_id'] ?? ''}' : currentUserUid;
              final newKey = SlotCounterService.keyFor(owner, newDate, newSlot);
              bool ok = false;
              try { ok = await SlotCounterService.reserve(newKey); } catch (_) {}
              if (!ok) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Ce créneau est complet ce jour-là. Choisissez-en un autre.'), backgroundColor: Colors.red));
                }
                return;
              }
              await SlotCounterService.release(d);
              await appt.reference.update({
                'status': 'rescheduled',
                'previous_status': d['status'] ?? '',
                'appointment_date': Timestamp.fromDate(newDate),
                'date_key': SlotCounterService.dateKey(newDate),
                'slot_key': newKey,
                'day': jours[newDate.weekday - 1],
                'time_slot': newSlot,
                'rescheduled_day': newDay,
                'rescheduled_slot': newSlot,
                'rescheduled_note': note,
                'updated_at': FieldValue.serverTimestamp(),
              });

              // ── Notification → Patient ──
              if (appt.patientId.isNotEmpty) {
                await NotificationService.sendNotification(
                  recipientUid: appt.patientId,
                  title: '📅 Rendez-vous reporté',
                  message: 'Le Dr. ${currentUserDisplayName.isNotEmpty ? currentUserDisplayName : "votre médecin"} a proposé de reporter votre rendez-vous au $newDay à $newSlot. Acceptez ou refusez dans « Mes rendez-vous ».${note.isNotEmpty ? " Motif : $note" : ""}',
                  type: 'appointment',
                  referenceId: appt.reference.id,
                );
              }
              // ── Notification → Médecin (confirmation de son action) ──
              await NotificationService.sendNotification(
                recipientUid: currentUserUid,
                title: '✅ Report envoyé',
                message: 'Vous avez reporté le rendez-vous de ${appt.patientName.isNotEmpty ? appt.patientName : "Patient"} au $newDay à $newSlot.',
                type: 'appointment',
                referenceId: appt.reference.id,
              );

              if (dCtx.mounted) Navigator.pop(dCtx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Rendez-vous reporté — le patient a été notifié ✓'),
                    backgroundColor: Color(0xFFE67E22),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                );
              }
            },
            child: Text(AppI18n.instance.t('doc_reschedule_confirm'), style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showPatientMedicalRecordDialog(BuildContext context, AppointmentsRecord appt) {
    final docs = List<Map<String, dynamic>>.from(
      appt.medicalDocuments.map((e) => Map<String, dynamic>.from(e as Map)),
    );
    // Tri chronologique décroissant (du plus récent au plus ancien)
    docs.sort((a, b) {
      final int tA = a['timestamp'] as int? ?? 0;
      final int tB = b['timestamp'] as int? ?? 0;
      return tB.compareTo(tA);
    });

    final crList = docs.where((d) => (d['category'] as String? ?? '').contains('Compte-rendu')).toList();
    final bioList = docs.where((d) => (d['category'] as String? ?? '').contains('biologiques') || (d['category'] as String? ?? '').contains('imagerie')).toList();
    final ordoList = docs.where((d) => (d['category'] as String? ?? '').contains('Ordonnances') || (d['category'] as String? ?? '').contains('traitements')).toList();
    final otherList = docs.where((d) => !crList.contains(d) && !bioList.contains(d) && !ordoList.contains(d)).toList();

    showDialog3D(
      context: context,
      builder: (dCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.folder_shared_rounded, color: Color(0xFF007560), size: 22),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Dossier patient — ${appt.patientName.isNotEmpty ? appt.patientName : "Patient"}',
                style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Container(
          width: double.maxFinite,
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (appt.appointmentCause.isNotEmpty) ...[
                  Text('Cause principale du rendez-vous :', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF007560))),
                  SizedBox(height: 2),
                  Text(appt.appointmentCause, style: GoogleFonts.outfit(fontSize: 12)),
                  SizedBox(height: 10),
                ],
                if (appt.symptoms.isNotEmpty) ...[
                  Text('Signes & symptômes actuels :', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0F8A7E))),
                  SizedBox(height: 2),
                  Text(appt.symptoms, style: GoogleFonts.outfit(fontSize: 12)),
                  SizedBox(height: 10),
                ],
                if (appt.hasMedicalRecord) ...[
                  Container(
                    padding: EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Color(0xFF00A884).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Color(0xFF00A884).withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.verified_user_outlined, color: Color(0xFF00A884), size: 18),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Le patient possède un dossier médical antérieur. Importation de l\'historique activée.',
                            style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF00A884)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 12),
                ],
                Text(
                  'Pièces classées par catégorie & chronologie :',
                  style: GoogleFonts.outfit(fontSize: 12.5, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),

                // 1. Comptes-rendus
                _buildCategoryGroup(
                  '1. Comptes-rendus (Consultation & Hospitalisation)',
                  crList,
                  Color(0xFF007560),
                  Icons.description_outlined,
                ),
                SizedBox(height: 10),

                // 2. Examens bio & imagerie
                _buildCategoryGroup(
                  '2. Examens biologiques & Imagerie (Radios, IRM)',
                  bioList,
                  Color(0xFF0F8A7E),
                  Icons.biotech_outlined,
                ),
                SizedBox(height: 10),

                // 3. Ordonnances & traitements
                _buildCategoryGroup(
                  '3. Ordonnances & Suivis de traitements',
                  ordoList,
                  Color(0xFF00A884),
                  Icons.medication_outlined,
                ),
                if (otherList.isNotEmpty) ...[
                  SizedBox(height: 10),
                  _buildCategoryGroup(
                    'Autres documents',
                    otherList,
                    Colors.grey.shade700,
                    Icons.attach_file,
                  ),
                ],
                if (docs.isEmpty && !appt.hasMedicalRecord)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'Aucune pièce jointe transmise pour ce rendez-vous.',
                      style: GoogleFonts.outfit(fontSize: 11.5, color: Colors.grey.shade600, fontStyle: FontStyle.italic),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          ElevatedButton3D(
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFF007560),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(dCtx),
            child: Text(AppI18n.instance.t('close')),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryGroup(String title, List<Map<String, dynamic>> items, Color color, IconData icon) {
    return Container(
      decoration: BoxDecoration(
        color: color.withOpacity(0.04),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      padding: EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.outfit(fontSize: 11.5, fontWeight: FontWeight.bold, color: color),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                child: Text('${items.length}', style: GoogleFonts.outfit(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
              ),
            ],
          ),
          if (items.isNotEmpty) ...[
            SizedBox(height: 6),
            ...items.map((item) {
              final isConfirmed = item['status'] == 'Confirmé';
              return Container(
                margin: EdgeInsets.only(top: 4),
                padding: EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Text(
                      item['date'] ?? '',
                      style: GoogleFonts.outfit(fontSize: 10.5, fontWeight: FontWeight.w600, color: Color(0xFF007560)),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item['title'] ?? 'Document',
                        style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.w500),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: isConfirmed ? Color(0xFF00A884).withOpacity(0.12) : Color(0xFFE67E22).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        item['status'] ?? 'Confirmé',
                        style: GoogleFonts.outfit(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: isConfirmed ? Color(0xFF00A884) : Color(0xFFE67E22),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ] else ...[
            Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text('Aucune pièce dans cette catégorie.', style: GoogleFonts.outfit(fontSize: 10, color: Colors.grey.shade500, fontStyle: FontStyle.italic)),
            ),
          ],
        ],
      ),
    );
  }

  // ─── Méthode helper : construit la liste filtrée pour chaque onglet ───
  Widget _buildAppointmentList(List<AppointmentsRecord> allAppts, String statusFilter) {
    // Filtrer par docteur
    final myAppts = allAppts.where((a) {
      final docId = a.doctorId;
      final docName = a.doctorName;
      if (docId.isNotEmpty && currentUserUid.isNotEmpty && docId == currentUserUid) return true;
      if (docId.isEmpty && docName.isNotEmpty && currentUserDisplayName.isNotEmpty && docName.toLowerCase() == currentUserDisplayName.toLowerCase()) return true;
      return false;
    }).toList()
      ..sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Filtrer par statut / onglet
    List<AppointmentsRecord> filtered;
    if (statusFilter == 'aujourdhui') {
      // "Aujourd'hui" :
      // - Les RDV de la date d'aujourd'hui
      // - OU les demandes en attente (pending) qui doivent être traitées
      filtered = myAppts.where((a) {
        if (a.status == 'pending') return true;
        final d = _parseApptDate(a);
        if (d != null) {
          return d.year == now.year && d.month == now.month && d.day == now.day;
        }
        return false;
      }).toList();
    } else if (statusFilter == 'confirmed') {
      filtered = myAppts.where((a) => a.status == 'confirmed').toList();
    } else if (statusFilter == 'rescheduled') {
      filtered = myAppts.where((a) => a.status == 'rescheduled').toList();
    } else if (statusFilter == 'refused') {
      filtered = myAppts.where((a) => a.status == 'refused' || a.status == 'cancelled').toList();
    } else if (statusFilter == 'avenir') {
      // "À venir" : rendez-vous confirmés futurs (après aujourd'hui)
      filtered = myAppts.where((a) {
        if (a.status == 'refused' || a.status == 'cancelled') return false;
        final d = _parseApptDate(a);
        if (d != null) {
          final dayDate = DateTime(d.year, d.month, d.day);
          return dayDate.isAfter(today);
        }
        return false;
      }).toList();
    } else {
      filtered = myAppts.where((a) => a.status == statusFilter).toList();
    }

    // Filtrer par période
    filtered = filtered.where(_matchesPeriod).toList();

    // Filtrer par recherche
    if (_agendaSearchQuery.isNotEmpty) {
      filtered = filtered.where((a) {
        final p = a.patientName.toLowerCase();
        final d = a.day.toLowerCase();
        final s = a.timeSlot.toLowerCase();
        return p.contains(_agendaSearchQuery) || d.contains(_agendaSearchQuery) || s.contains(_agendaSearchQuery);
      }).toList();
    }

        if (filtered.isEmpty) {
          String emptyMsg = 'Aucun rendez-vous';
          IconData emptyIcon = Icons.event_available_outlined;
          if (statusFilter == 'pending') {
            emptyMsg = 'Aucun rendez-vous en attente';
          } else if (statusFilter == 'confirmed') {
            emptyMsg = 'Aucun rendez-vous validé';
            emptyIcon = Icons.check_circle_outline;
          } else if (statusFilter == 'rescheduled') {
            emptyMsg = 'Aucun rendez-vous reporté';
            emptyIcon = Icons.schedule;
          } else if (statusFilter == 'refused') {
            emptyMsg = 'Aucun rendez-vous refusé';
            emptyIcon = Icons.cancel_outlined;
          } else if (statusFilter == 'avenir') {
            emptyMsg = 'Aucun rendez-vous à venir';
            emptyIcon = Icons.calendar_today_outlined;
          }
          return Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(emptyIcon, size: 56, color: FlutterFlowTheme.of(context).secondaryText),
                  SizedBox(height: 16),
                  Text(emptyMsg, style: FlutterFlowTheme.of(context).bodyMedium.copyWith(color: FlutterFlowTheme.of(context).secondaryText)),
                ],
              ),
            ),
          );
        }

        return Padding(
          padding: EdgeInsets.all(24),
          child: ListView3D.separated(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            itemCount: filtered.length,
            separatorBuilder: (_, __) => SizedBox(height: 14),
            itemBuilder: (context, idx) {
              final appt = filtered[idx];

              // Couleurs et label du statut
              Color statusColor;
              Color statusBg;
              String statusLabel;
              switch (appt.status) {
                case 'confirmed':
                  statusColor = Color(0xFF00A884);
                  statusBg = Color(0xFFE8F5E9);
                  statusLabel = 'Validé';
                  break;
                case 'rescheduled':
                  statusColor = Color(0xFFE67E22);
                  statusBg = Color(0xFFFFF3CD);
                  statusLabel = 'Reporté';
                  break;
                case 'refused':
                  statusColor = Colors.red.shade700;
                  statusBg = Color(0xFFFFEBEE);
                  statusLabel = 'Refusé';
                  break;
                case 'cancelled':
                  statusColor = Colors.grey.shade700;
                  statusBg = Color(0xFFEEEEEE);
                  statusLabel = 'Annulé';
                  break;
                default:
                  statusColor = Color(0xFFFF9800);
                  statusBg = Color(0xFFFFF3CD);
                  statusLabel = 'En attente';
              }

              return Container(
                decoration: BoxDecoration(
                  color: FlutterFlowTheme.of(context).secondaryBackground,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: FlutterFlowTheme.of(context).alternate),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: Offset(0, 2)),
                  ],
                ),
                child: Padding(
                  padding: EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 36, height: 36,
                                decoration: BoxDecoration(color: FlutterFlowTheme.of(context).accent2, shape: BoxShape.circle),
                                child: Icon(Icons.person_outline, color: FlutterFlowTheme.of(context).primary, size: 20),
                              ),
                              SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    appt.patientName.isNotEmpty ? appt.patientName : 'Patient',
                                    style: FlutterFlowTheme.of(context).bodyMedium.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    appt.appointmentType.isNotEmpty ? appt.appointmentType : appt.consultMode,
                                    style: FlutterFlowTheme.of(context).labelSmall.copyWith(color: FlutterFlowTheme.of(context).secondaryText),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(20)),
                            child: Text(statusLabel, style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                      SizedBox(height: 10),
                      Divider(height: 1),
                      SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(Icons.today_outlined, size: 16, color: Color(0xFF0F8A7E)),
                          SizedBox(width: 6),
                          Text(
                            '${appt.day}  •  ${appt.timeSlot}',
                            style: FlutterFlowTheme.of(context).labelSmall.copyWith(color: Color(0xFF0F8A7E), fontWeight: FontWeight.w500),
                          ),
                          SizedBox(width: 12),
                          Icon(Icons.video_call_outlined, size: 16, color: FlutterFlowTheme.of(context).success),
                          SizedBox(width: 4),
                          Text(
                            appt.consultMode,
                            style: FlutterFlowTheme.of(context).labelSmall.copyWith(color: FlutterFlowTheme.of(context).success),
                          ),
                        ],
                      ),
                      // Acompte (simulation MoMo)
                      if (appt.snapshotData['payment_status'] == 'deposit_paid_30') ...[
                        SizedBox(height: 6),
                        Text(
                          '✅ Acompte de ${appt.snapshotData['deposit_amount'] ?? 0} FCFA payé (TEST)',
                          style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF00A884)),
                        ),
                      ] else if (appt.snapshotData['payment_status'] == 'to_pay_deposit') ...[
                        SizedBox(height: 6),
                        Text(
                          '⏳ Acompte de ${appt.snapshotData['deposit_amount'] ?? 0} FCFA non réglé par le patient',
                          style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.orange.shade800),
                        ),
                      ],
                      // Dossier médical
                      if (appt.appointmentCause.isNotEmpty || appt.symptoms.isNotEmpty || appt.hasMedicalRecord || appt.medicalDocuments.isNotEmpty) ...[
                        SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: FlutterFlowTheme.of(context).primaryBackground,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: FlutterFlowTheme.of(context).alternate),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (appt.appointmentCause.isNotEmpty)
                                Text('Motif : ${appt.appointmentCause}', style: GoogleFonts.outfit(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF007560))),
                              if (appt.symptoms.isNotEmpty)
                                Padding(
                                  padding: EdgeInsets.only(top: 2),
                                  child: Text('Symptômes : ${appt.symptoms}', style: GoogleFonts.outfit(fontSize: 11, color: FlutterFlowTheme.of(context).primaryText)),
                                ),
                              SizedBox(height: 4),
                              InkWell(
                                onTap: () => _showPatientMedicalRecordDialog(context, appt),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.folder_shared_outlined, size: 14, color: Color(0xFF0F8A7E)),
                                    SizedBox(width: 4),
                                    Text(
                                      appt.hasMedicalRecord ? AppI18n.instance.t('doc_view_full_dmp') : '${AppI18n.instance.t('doc_view_full_dmp')} (${appt.medicalDocuments.length})',
                                      style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0F8A7E), decoration: TextDecoration.underline),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      // Boutons d'action (seulement pour pending)
                      if (appt.status == 'pending') ...[
                        SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () async {
                                  await appt.reference.update({'status': 'confirmed', 'updated_at': FieldValue.serverTimestamp()});
                                  if (appt.patientId.isNotEmpty) {
                                    await NotificationService.sendNotification(
                                      recipientUid: appt.patientId,
                                      title: '✅ Rendez-vous confirmé',
                                      message: 'Le Dr. ${currentUserDisplayName.isNotEmpty ? currentUserDisplayName : "votre médecin"} a confirmé votre rendez-vous.',
                                      type: 'appointment',
                                      referenceId: appt.reference.id,
                                    );
                                  }
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Rendez-vous validé ✓'), backgroundColor: Color(0xFF00A884), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                                    );
                                  }
                                },
                                child: Container(
                                  height: 36,
                                  decoration: BoxDecoration(color: Color(0xFF00A884), borderRadius: BorderRadius.circular(8)),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.check_circle_outline, color: Colors.white, size: 16),
                                      SizedBox(width: 4),
                                      Text(AppI18n.instance.t('doc_validate'), style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 6),
                            Expanded(
                              child: GestureDetector(
                                onTap: () async => await _rescheduleAppointment(context, appt),
                                child: Container(
                                  height: 36,
                                  decoration: BoxDecoration(color: Color(0xFFE67E22), borderRadius: BorderRadius.circular(8)),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.schedule, color: Colors.white, size: 16),
                                      SizedBox(width: 4),
                                      Text(AppI18n.instance.t('doc_reschedule'), style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 6),
                            Expanded(
                              child: GestureDetector(
                                onTap: () async {
                                  final confirm = await showDialog3D<bool>(
                                    context: context,
                                    builder: (dCtx) => AlertDialog(
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                      title: Text3D(child: Text('Refuser le rendez-vous ?', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16))),
                                      content: Text('Le patient sera averti que sa demande a été refusée.'),
                                      actions: [
                                        TextButton3D(onPressed: () => Navigator.pop(dCtx, false), child: Text(AppI18n.instance.t('cancel'), style: TextStyle(color: Colors.grey.shade600))),
                                        ElevatedButton3D(
                                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                                          onPressed: () => Navigator.pop(dCtx, true),
                                          child: Text(AppI18n.instance.t('doc_refuse')),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirm == true) {
                                    await appt.reference.update({
                                      'status': 'refused',
                                      if (appt.snapshotData['payment_status'] == 'deposit_paid_30') 'refund_status': 'to_refund',
                                      'updated_at': FieldValue.serverTimestamp(),
                                    });
                                    await SlotCounterService.release(appt.snapshotData);
                                    if (appt.patientId.isNotEmpty) {
                                      await NotificationService.sendNotification(
                                        recipientUid: appt.patientId,
                                        title: '❌ Rendez-vous refusé',
                                        message: 'Le Dr. ${currentUserDisplayName.isNotEmpty ? currentUserDisplayName : "votre médecin"} ne peut pas accepter ce rendez-vous.',
                                        type: 'appointment',
                                        referenceId: appt.reference.id,
                                      );
                                    }
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Rendez-vous refusé.'), backgroundColor: Colors.red, behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                                      );
                                    }
                                  }
                                },
                                child: Container(
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: FlutterFlowTheme.of(context).primaryBackground,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.red.shade300),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.cancel_outlined, color: Colors.red.shade600, size: 16),
                                      SizedBox(width: 4),
                                      Text(AppI18n.instance.t('doc_refuse'), style: TextStyle(color: Colors.red.shade600, fontWeight: FontWeight.w600, fontSize: 12)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      // Reporter button pour confirmed
                      if (appt.status == 'confirmed') ...[
                        SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (appt.snapshotData['consult_mode'] == 'teleconsultation')
                              TextButton3D.icon(
                                icon: const Icon(Icons.videocam_rounded, size: 16),
                                label: const Text('Visio'),
                                onPressed: () => context.pushNamed(TeleconsultationWidget.routeName, queryParameters: {
                                  'appointmentId': appt.reference.id,
                                  'patientName': (appt.snapshotData['patient_name'] ?? '').toString(),
                                }),
                              ),
                            TextButton3D.icon(
                              icon: const Icon(Icons.task_alt_rounded, size: 16, color: Color(0xFF007560)),
                              label: const Text('Terminer', style: TextStyle(color: Color(0xFF007560))),
                              onPressed: () => _completeAppointment(context, appt),
                            ),
                            const SizedBox(width: 6),
                            InkWell(
                              onTap: () => _rescheduleAppointment(context, appt),
                              child: Container(
                                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Color(0xFFE67E22).withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.schedule, size: 14, color: Color(0xFFE67E22)),
                                    SizedBox(width: 4),
                                    Text('Reporter', style: TextStyle(color: Color(0xFFE67E22), fontSize: 11, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        );
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => AgendaModel());

    _model.tabBarController = TabController(
      vsync: this,
      length: 5,
      initialIndex: 0,
    )..addListener(() => safeSetState(() {}));

    _initStreams();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Garde-fou : cet espace est reserve aux comptes médecins.
      await guardRole(context, 'medecin');
    });
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _initStreams();

    return ListenableBuilder(
      listenable: AppI18n.instance,
      builder: (context, _) {
    if (currentUserUid.isEmpty) {
      return Scaffold(
        key: scaffoldKey,
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
        body: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(
              FlutterFlowTheme.of(context).primary,
            ),
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          flexibleSpace: const HeaderWavesBackground(),
          automaticallyImplyLeading: false,
          title: Text3D(child: Text(
            AppI18n.instance.t('doc_my_rdv_title'),
            style: FlutterFlowTheme.of(context).titleLarge.override(
                  font: GoogleFonts.outfit(
                    fontWeight: FontWeight.w600,
                  ),
                  color: FlutterFlowTheme.of(context).alternate,
                  fontSize: 16.0,
                  letterSpacing: 0.0,
                ),
          )),
          actions: const [],
          centerTitle: true,
          elevation: 2.0,
        ),
        body: Container(
          height: double.infinity,
          child: Stack(
            alignment: AlignmentDirectional(0.0, -1.0),
            children: [
              SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(
                          20.0, 14.0, 20.0, 12.0),
                      child: Row(
                        mainAxisSize: MainAxisSize.max,
                        mainAxisAlignment: MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 4.0,
                            height: 24.0,
                            decoration: BoxDecoration(
                              color: Color(0xFF007560),
                              borderRadius: BorderRadius.circular(2.0),
                              shape: BoxShape.rectangle,
                            ),
                          ),
                          Text(
                            AppI18n.instance.t('doc_my_rdv_title'),
                            style: FlutterFlowTheme.of(context)
                                .titleLarge
                                .override(
                                  font: GoogleFonts.outfit(
                                    fontWeight: FontWeight.bold,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .titleLarge
                                        .fontStyle,
                                  ),
                                  color:
                                      FlutterFlowTheme.of(context).primaryText,
                                  letterSpacing: 0.0,
                                  fontWeight: FontWeight.bold,
                                  fontStyle: FlutterFlowTheme.of(context)
                                      .titleLarge
                                      .fontStyle,
                                  lineHeight: 1.4,
                                ),
                          ),
                        ].divide(SizedBox(width: 8.0)),
                      ),
                    ),
                    Container(
                      width: double.infinity,
                      height: MediaQuery.sizeOf(context).height * 0.8,
                      decoration: BoxDecoration(),
                      child: Column(
                        children: [
                          // ─── FILTRE PAR PÉRIODE (DIVISÉ PAR SEMAINE ET MOIS) ───
                          _buildPeriodSelector(),
                          Align(
                            alignment: Alignment(-1.0, 0),
                            child: TabBar(
                              isScrollable: true,
                              tabAlignment: TabAlignment.start,
                              labelColor:
                                  FlutterFlowTheme.of(context).primaryText,
                              unselectedLabelColor:
                                  FlutterFlowTheme.of(context).secondaryText,
                              labelStyle: FlutterFlowTheme.of(context)
                                  .titleMedium
                                  .override(
                                    font: GoogleFonts.outfit(
                                      fontWeight: FlutterFlowTheme.of(context)
                                          .titleMedium
                                          .fontWeight,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .titleMedium
                                          .fontStyle,
                                    ),
                                    letterSpacing: 0.0,
                                    fontWeight: FlutterFlowTheme.of(context)
                                        .titleMedium
                                        .fontWeight,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .titleMedium
                                        .fontStyle,
                                  ),
                              unselectedLabelStyle: FlutterFlowTheme.of(context)
                                  .titleMedium
                                  .override(
                                    font: GoogleFonts.outfit(
                                      fontWeight: FlutterFlowTheme.of(context)
                                          .titleMedium
                                          .fontWeight,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .titleMedium
                                          .fontStyle,
                                    ),
                                    letterSpacing: 0.0,
                                    fontWeight: FlutterFlowTheme.of(context)
                                        .titleMedium
                                        .fontWeight,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .titleMedium
                                        .fontStyle,
                                  ),
                              indicatorColor:
                                  FlutterFlowTheme.of(context).tertiary,
                              tabs: [
                                Tab(text: AppI18n.instance.t('doc_tab_today')),
                                Tab(text: AppI18n.instance.t('doc_tab_validated')),
                                Tab(text: AppI18n.instance.t('doc_tab_rescheduled')),
                                Tab(text: AppI18n.instance.t('doc_tab_refused')),
                                Tab(text: AppI18n.instance.t('doc_tab_upcoming')),
                              ],
                              controller: _model.tabBarController,
                              onTap: (i) async {
                                [() async {}, () async {}, () async {}, () async {}, () async {}][i]();
                              },
                            ),
                          ),
                          Expanded(
                            child: StreamBuilder<List<AppointmentsRecord>>(
                              stream: _allAppointmentsStream,
                              builder: (context, snapshot) {
                                if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                                  return Center(
                                    child: CircularProgressIndicator(
                                      color: FlutterFlowTheme.of(context).tertiary,
                                    ),
                                  );
                                }
                                if (snapshot.hasError) {
                                  return Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(32),
                                      child: Text(
                                        'Erreur de chargement',
                                        style: FlutterFlowTheme.of(context).labelMedium,
                                      ),
                                    ),
                                  );
                                }
                                final allAppts = List<AppointmentsRecord>.from(snapshot.data ?? []);
                                return TabBarView(
                                  controller: _model.tabBarController,
                                  children: [
                                    _buildAppointmentList(allAppts, 'aujourdhui'),
                                    _buildAppointmentList(allAppts, 'confirmed'),
                                    _buildAppointmentList(allAppts, 'rescheduled'),
                                    _buildAppointmentList(allAppts, 'refused'),
                                    _buildAppointmentList(allAppts, 'avenir'),
                                  ],
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Align(
                alignment: AlignmentDirectional(0.0, 1.0),
                child: NavBarDoctorWidget(),
              ),
            ],
          ),
        ),
      ),
    );
      },
    );
  }
}

