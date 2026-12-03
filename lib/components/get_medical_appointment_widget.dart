import '/flutter_flow/flutter_flow_choice_chips.dart';
import '/backend/slot_counter_service.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/flutter_flow/flutter_flow_drop_down.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/flutter_flow/form_field_controller.dart';
import '/backend/backend.dart';
import '/auth/firebase_auth/auth_util.dart';
import 'dart:ui';
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '/backend/doctor_fees.dart';
import '/backend/momo_service.dart';
import '/components/deposit_pay_dialog.dart';
import 'package:provider/provider.dart';
import 'get_medical_appointment_model.dart';
import '/backend/notification_service.dart';
import '/backend/clinic_services_util.dart';
export 'get_medical_appointment_model.dart';

/// Book a medical appointement with a clinic
class GetMedicalAppointmentWidget extends StatefulWidget {
  const GetMedicalAppointmentWidget({
    super.key,
    required this.isDoctorView,
    this.doctorName,
    this.doctorId,
    this.clinicId,
    this.clinicName,
    this.initialServiceId,
    this.initialServiceName,
    this.initialPrestation,
  });

  final bool? isDoctorView;
  final String? doctorName;
  final String? doctorId;
  final String? clinicId;
  final String? clinicName;

  /// Service choisi directement depuis la carte de la clinique.
  final String? initialServiceId;
  final String? initialServiceName;

  /// Prestation (service ou examen) choisie sur la fiche du médecin.
  final Map<String, dynamic>? initialPrestation;

  @override
  State<GetMedicalAppointmentWidget> createState() =>
      _GetMedicalAppointmentWidgetState();
}

class _GetMedicalAppointmentWidgetState
    extends State<GetMedicalAppointmentWidget> {
  late GetMedicalAppointmentModel _model;
  DateTime? _customDate;
  TimeOfDay? _customTime;

  // ── Dossier Médical & Antécédents ──
  bool _hasMedicalRecord = false;
  bool _shareExistingRecord = true;
  final TextEditingController _symptomsController = TextEditingController();
  final TextEditingController _causeController = TextEditingController();
  final List<Map<String, dynamic>> _attachedDocuments = [];
  String? _validationError;

  // ── Service de la clinique choisi par le patient ──
  String? _selectedServiceId;
  String _selectedServiceName = '';
  bool _serviceLocked = false;

  // ── Prestations & Examens dynamiques (Firestore) ──
  final Set<String> _selectedPrestationIds = {};
  final List<Map<String, dynamic>> _selectedPrestations = [];

  // Tarifs du médecin choisi (vide pour un établissement).
  Map<String, dynamic> _doctorFees = const {};
  Future<void>? _feesLoading;

  /// Rendez-vous dans une clinique ou un établissement : pas d'acompte, paiement sur place.
  bool get _isClinic => (widget.clinicId ?? '').isNotEmpty;

  double _calculateTotalPrice() {
    double total = 0.0;
    for (final p in _selectedPrestations) {
      final priceRaw = (p['price'] ?? '0').toString().replaceAll(RegExp(r'[^0-9]'), '');
      total += double.tryParse(priceRaw) ?? 0.0;
    }
    if (total <= 0.0 && !_isClinic) {
      total = (doctorFee(_doctorFees, _consultMode) ?? 15000).toDouble();
    }
    return total;
  }

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => GetMedicalAppointmentModel());
    final doctorId = widget.doctorId ?? '';
    if (doctorId.isNotEmpty) {
      _feesLoading = loadDoctorFees(doctorId).then((fees) {
        if (mounted) safeSetState(() => _doctorFees = fees);
      });
    }
    if ((widget.initialServiceId ?? '').isNotEmpty) {
      _selectedServiceId = widget.initialServiceId;
      _selectedServiceName = widget.initialServiceName ?? '';
      _serviceLocked = true;
    }
    final p = widget.initialPrestation;
    if (p != null) {
      final id = (p['id'] ?? '').toString();
      _selectedPrestationIds.add(id);
      _selectedPrestations.add({
        'id': id,
        'title': (p['title'] ?? p['name'] ?? 'Prestation').toString(),
        'price': (p['price'] ?? '').toString(),
        'duration': (p['duration'] ?? '').toString(),
        'desc': (p['desc'] ?? '').toString(),
        'type': (p['type'] ?? 'service').toString(),
      });
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _symptomsController.dispose();
    _causeController.dispose();
    _model.maybeDispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional(0.0, 1.0),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(0.0, 45.0, 0.0, 0.0),
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            color: FlutterFlowTheme.of(context).secondaryBackground,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24.0),
              topRight: Radius.circular(24.0),
            ),
          ),
          child: SafeArea(
            top: false,
            bottom: true,
            child: Padding(
              padding: EdgeInsets.all(14.0),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.max,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      Flexible(
                        child: Align(
                          alignment: AlignmentDirectional(1.0, -1.0),
                          child: InkWell(
                            splashColor: Colors.transparent,
                            focusColor: Colors.transparent,
                            hoverColor: Colors.transparent,
                            highlightColor: Colors.transparent,
                            onTap: () async {
                              Navigator.pop(context);
                            },
                            child: Icon(
                              Icons.close_outlined,
                              color: FlutterFlowTheme.of(context).tertiary,
                              size: 26.0,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Divider(
                    thickness: 2.0,
                    indent: 150.0,
                    endIndent: 150.0,
                    color: FlutterFlowTheme.of(context).alternate,
                  ),
                  Padding(
                    padding:
                        EdgeInsetsDirectional.fromSTEB(0.0, 16.0, 0.0, 0.0),
                    child: Text(
                      _isClinic ? 'RENDEZ-VOUS DANS L\'ÉTABLISSEMENT' : 'PRENEZ UN RENDEZ-VOUS',
                      style: FlutterFlowTheme.of(context).labelLarge.override(
                            font: GoogleFonts.outfit(
                              fontWeight: FontWeight.bold,
                              fontStyle: FlutterFlowTheme.of(context)
                                  .labelLarge
                                  .fontStyle,
                            ),
                            color: FlutterFlowTheme.of(context).primaryText,
                            letterSpacing: 0.0,
                            fontWeight: FontWeight.bold,
                            fontStyle: FlutterFlowTheme.of(context)
                                .labelLarge
                                .fontStyle,
                            lineHeight: 1.4,
                          ),
                    ),
                  ),
                  if (_isClinic && (widget.clinicName ?? '').isNotEmpty)
                    Text(widget.clinicName!,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(
                            fontSize: 17, fontWeight: FontWeight.bold, color: const Color(0xFF007560))),
                  if (_isClinic) _buildClinicServicePicker(),
                  if ((widget.clinicId ?? '').isEmpty)
                  Align(
                    alignment: AlignmentDirectional(-1.0, 0.0),
                    child: Padding(
                      padding:
                          EdgeInsetsDirectional.fromSTEB(0.0, 16.0, 0.0, 0.0),
                      child: Text(
                        'Type',
                        style: FlutterFlowTheme.of(context).labelLarge.override(
                              font: GoogleFonts.outfit(
                                fontWeight: FontWeight.w600,
                                fontStyle: FlutterFlowTheme.of(context)
                                    .labelLarge
                                    .fontStyle,
                              ),
                              color: FlutterFlowTheme.of(context).secondaryText,
                              letterSpacing: 0.0,
                              fontWeight: FontWeight.w600,
                              fontStyle: FlutterFlowTheme.of(context)
                                  .labelLarge
                                  .fontStyle,
                              lineHeight: 1.4,
                            ),
                      ),
                    ),
                  ),
                  if (widget!.isDoctorView == false && (widget.clinicId ?? '').isEmpty)
                    Padding(
                      padding:
                          EdgeInsetsDirectional.fromSTEB(0.0, 14.0, 0.0, 0.0),
                      child: FlutterFlowChoiceChips(
                        options: [
                          ChipData('Radio'),
                          ChipData('Echographie'),
                          ChipData('IRM'),
                          ChipData('ECG'),
                          ChipData('Analyse'),
                          ChipData('Scanner')
                        ],
                        onChanged: (val) => safeSetState(
                            () => _model.typeValue = val?.firstOrNull),
                        selectedChipStyle: ChipStyle(
                          backgroundColor: Color(0xFF007560),
                          textStyle:
                              FlutterFlowTheme.of(context).bodyMedium.override(
                                    font: GoogleFonts.outfit(
                                      fontWeight: FlutterFlowTheme.of(context)
                                          .bodyMedium
                                          .fontWeight,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .bodyMedium
                                          .fontStyle,
                                    ),
                                    color: FlutterFlowTheme.of(context)
                                        .secondaryBackground,
                                    letterSpacing: 0.0,
                                    fontWeight: FlutterFlowTheme.of(context)
                                        .bodyMedium
                                        .fontWeight,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .bodyMedium
                                        .fontStyle,
                                  ),
                          iconColor:
                              FlutterFlowTheme.of(context).secondaryBackground,
                          iconSize: 16.0,
                          elevation: 0.0,
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                        unselectedChipStyle: ChipStyle(
                          backgroundColor:
                              FlutterFlowTheme.of(context).primaryBackground,
                          textStyle: FlutterFlowTheme.of(context)
                              .bodyMedium
                              .override(
                                font: GoogleFonts.outfit(
                                  fontWeight: FlutterFlowTheme.of(context)
                                      .bodyMedium
                                      .fontWeight,
                                  fontStyle: FlutterFlowTheme.of(context)
                                      .bodyMedium
                                      .fontStyle,
                                ),
                                color:
                                    FlutterFlowTheme.of(context).secondaryText,
                                letterSpacing: 0.0,
                                fontWeight: FlutterFlowTheme.of(context)
                                    .bodyMedium
                                    .fontWeight,
                                fontStyle: FlutterFlowTheme.of(context)
                                    .bodyMedium
                                    .fontStyle,
                              ),
                          iconColor: FlutterFlowTheme.of(context).secondaryText,
                          iconSize: 16.0,
                          elevation: 0.0,
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                        chipSpacing: 14.0,
                        rowSpacing: 12.0,
                        multiselect: false,
                        alignment: WrapAlignment.start,
                        controller: _model.typeValueController ??=
                            FormFieldController<List<String>>(
                          [],
                        ),
                        wrapped: true,
                      ),
                    ),
                  Padding(
                    padding:
                        EdgeInsetsDirectional.fromSTEB(0.0, 20.0, 0.0, 0.0),
                    child: Container(
                      width: double.infinity,
                      child: Padding(
                        padding: EdgeInsets.zero,
                        child: Column(
                          mainAxisSize: MainAxisSize.max,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isClinic ? 'Date et heure souhaitées' : 'Creneau',
                              style: FlutterFlowTheme.of(context)
                                  .headlineSmall
                                  .override(
                                    font: GoogleFonts.outfit(
                                      fontWeight: FontWeight.w600,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .headlineSmall
                                          .fontStyle,
                                    ),
                                    color: FlutterFlowTheme.of(context)
                                        .primaryText,
                                    fontSize: 14.0,
                                    letterSpacing: 0.0,
                                    fontWeight: FontWeight.w600,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .headlineSmall
                                        .fontStyle,
                                  ),
                              overflow: TextOverflow.ellipsis,
                            ),
                              Container(
                                width: double.infinity,
                                padding: EdgeInsets.only(top: 10.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: OutlinedButton3D.icon(
                                            style: OutlinedButton.styleFrom(
                                              padding: EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                                              side: BorderSide(color: FlutterFlowTheme.of(context).alternate),
                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                            ),
                                            icon: Icon(Icons.calendar_today, size: 16),
                                            label: Text(
                                              _customDate == null
                                                  ? 'Sélectionner date'
                                                  : '${_customDate!.day}/${_customDate!.month}/${_customDate!.year}',
                                              style: GoogleFonts.outfit(fontSize: 12),
                                            ),
                                            onPressed: () async {
                                              final now = DateTime.now();
                                              final picked = await showDatePicker(
                                                context: context,
                                                initialDate: _customDate ?? now,
                                                firstDate: now,
                                                lastDate: now.add(Duration(days: 365)),
                                              );
                                              if (picked != null) {
                                                safeSetState(() => _customDate = picked);
                                              }
                                            },
                                          ),
                                        ),
                                        SizedBox(width: 10),
                                        Expanded(
                                          child: OutlinedButton3D.icon(
                                            style: OutlinedButton.styleFrom(
                                              padding: EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                                              side: BorderSide(color: FlutterFlowTheme.of(context).alternate),
                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                            ),
                                            icon: Icon(Icons.access_time, size: 16),
                                            label: Text(
                                              _customTime == null
                                                  ? 'Choisir heure'
                                                  : '${_customTime!.hour.toString().padLeft(2, '0')}:${_customTime!.minute.toString().padLeft(2, '0')}',
                                              style: GoogleFonts.outfit(fontSize: 12),
                                            ),
                                            onPressed: () async {
                                              final picked = await showTimePicker(
                                                context: context,
                                                initialTime: _customTime ?? TimeOfDay.now(),
                                              );
                                              if (picked != null) {
                                                safeSetState(() => _customTime = picked);
                                              }
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                        ),
                      ),
                    ),
                  ),
                  if (widget!.isDoctorView == true)
                    Padding(
                      padding:
                          EdgeInsetsDirectional.fromSTEB(0.0, 20.0, 0.0, 0.0),
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color:
                              FlutterFlowTheme.of(context).secondaryBackground,
                          borderRadius: BorderRadius.circular(12.0),
                          border: Border.all(
                            color: FlutterFlowTheme.of(context).alternate,
                          ),
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(14.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.max,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Type de consultation',
                                style: FlutterFlowTheme.of(context)
                                    .headlineSmall
                                    .override(
                                      font: GoogleFonts.outfit(
                                        fontWeight: FontWeight.w600,
                                        fontStyle: FlutterFlowTheme.of(context)
                                            .headlineSmall
                                            .fontStyle,
                                      ),
                                      color: FlutterFlowTheme.of(context)
                                          .primaryText,
                                      fontSize: 14.0,
                                      letterSpacing: 0.0,
                                      fontWeight: FontWeight.w600,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .headlineSmall
                                          .fontStyle,
                                    ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              _buildConsultModeOptions(),
                            ].divide(SizedBox(height: 10.0)),
                          ),
                        ),
                      ),
                    ),
                  if (widget.initialPrestation != null && _selectedPrestations.isNotEmpty)
                    _buildChosenPrestation(),
                  if (widget.isDoctorView == false && (widget.clinicId ?? '').isEmpty)
                    _buildDynamicPrestationsSection(),
                  // ── Section Dossier Médical & Antécédents ──
                  _buildMedicalRecordSection(context),
                  if (_isClinic)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF007560).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '💳 Aucun acompte : vous payez sur place, à la caisse de l\'établissement.',
                        style: GoogleFonts.outfit(
                            fontSize: 12.5, fontWeight: FontWeight.w600, color: const Color(0xFF007560)),
                      ),
                    ),
                  if (_validationError != null)
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(0.0, 12.0, 0.0, 0.0),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDEDED),
                          borderRadius: BorderRadius.circular(12.0),
                          border: Border.all(color: Colors.red.shade300),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.error_outline_rounded, color: Colors.red.shade700, size: 18.0),
                            const SizedBox(width: 8.0),
                            Expanded(
                              child: Text(
                                _validationError!,
                                style: GoogleFonts.outfit(
                                  fontSize: 12.5,
                                  color: Colors.red.shade800,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => safeSetState(() => _validationError = null),
                              child: Icon(Icons.close_rounded, size: 16.0, color: Colors.red.shade700),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Padding(
                    padding:
                        EdgeInsetsDirectional.fromSTEB(0.0, 16.0, 0.0, 0.0),
                    child: InkWell(
                      splashColor: Colors.transparent,
                      focusColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      onTap: () async {
                        // ── Validation ──────────────────────────────────────
                        final selectedType = _model.typeValue;

                        // Determine selected day & time slot
                        String selectedDay = '';
                        String selectedSlot = '';
                        if (_customDate != null && _customTime != null) {
                          selectedDay = '${_customDate!.day.toString().padLeft(2, '0')}/${_customDate!.month.toString().padLeft(2, '0')}/${_customDate!.year}';
                          selectedSlot = '${_customTime!.hour.toString().padLeft(2, '0')}:${_customTime!.minute.toString().padLeft(2, '0')}';
                        } else if (_model.selectedCreneauValue == true) {
                          selectedDay = 'Lundi';
                          selectedSlot = _model.dropDownValue1 ?? '8h - 10h';
                        } else if (_model.ktbValue1 == true) {
                          selectedDay = 'Mardi';
                          selectedSlot = _model.dropDownValue2 ?? '8h - 10h';
                        } else if (_model.ktbValue2 == true) {
                          selectedDay = 'Mercredi';
                          selectedSlot = _model.dropDownValue3 ?? '8h - 10h';
                        } else if (_model.ktbValue3 == true) {
                          selectedDay = 'Jeudi';
                          selectedSlot = _model.dropDownValue4 ?? '8h - 10h';
                        } else if (_model.ktbValue4 == true) {
                          selectedDay = 'Vendredi';
                          selectedSlot = _model.dropDownValue5 ?? '8h - 10h';
                        } else if (_model.ktbValue5 == true) {
                          selectedDay = 'Samedi';
                          selectedSlot = _model.dropDownValue6 ?? '8h - 10h';
                        }

                        if (selectedDay.isEmpty) {
                          safeSetState(() {
                            _validationError = 'Veuillez sélectionner un créneau disponible.';
                          });
                          return;
                        }

                        if ((widget.clinicId ?? '').isNotEmpty && _selectedServiceId == null) {
                          safeSetState(() {
                            _validationError = 'Veuillez choisir le service de la clinique qui vous recevra.';
                          });
                          return;
                        }

                        // ── Contrôle obligatoire du Dossier Médical / Symptômes ──
                        if (!_hasMedicalRecord) {
                          if (_symptomsController.text.trim().isEmpty ||
                              _causeController.text.trim().isEmpty) {
                            safeSetState(() {
                              _validationError =
                                  'Veuillez obligatoirement renseigner vos signes/symptômes et la cause principale de votre consultation.';
                            });
                            return;
                          }
                        }

                        if (_validationError != null) {
                          safeSetState(() => _validationError = null);
                        }

                        // Determine consultation mode
                        String consultMode = 'cabinet';
                        if (_model.domicileValue == true) {
                          consultMode = 'domicile';
                        } else if (_model.teleconsultValue1 == true ||
                            _model.teleconsultValue2 == true) {
                          consultMode = 'teleconsultation';
                        }

                        // ── Acompte de 30% payé à la réservation (MoMo, mode test) ; le solde se paie sur place.
                        await _feesLoading;
                        final totalPrice = _calculateTotalPrice();
                        // Sans simulation, aucun paiement en ligne : tout se règle sur place.
                        final depositAmount = momoSimulation && !_isClinic ? (totalPrice * 0.3).round() : 0;

                        // ── Vraie date du rendez-vous et place disponible sur le créneau ──
                        final apptDate = SlotCounterService.nextDateFor(selectedDay);
                        final owner = (widget.clinicId ?? '').isNotEmpty
                            ? '${widget.clinicId}_${_selectedServiceId ?? ''}'
                            : (widget.doctorId ?? '');
                        final slotKey = SlotCounterService.keyFor(owner, apptDate, selectedSlot);
                        bool hasPlace = false;
                        try {
                          hasPlace = await SlotCounterService.reserve(slotKey);
                        } catch (_) {}
                        if (!hasPlace) {
                          safeSetState(() {
                            _validationError = 'Ce créneau est complet le $selectedDay ${apptDate.day.toString().padLeft(2, '0')}/${apptDate.month.toString().padLeft(2, '0')}. Choisissez un autre créneau.';
                          });
                          return;
                        }

                        String? depositPhone;
                        if (depositAmount > 0) {
                          if (context.mounted) depositPhone = await askDepositPhone(context, depositAmount);
                          if (depositPhone == null) {
                            await SlotCounterService.release({'slot_key': slotKey});
                            safeSetState(() => _validationError =
                                'Rendez-vous non envoyé : l\'acompte de $depositAmount FCFA est nécessaire.');
                            return;
                          }
                        }

                        // ── Save to Firestore avec statut 'pending' et dossier médical ──
                        try {
                          final apptRef = await AppointmentsRecord.collection.add({
                            'patient_ref': currentUserReference,
                            'patient_id': currentUserUid,
                            'patient_uid': currentUserUid,
                            'patient_name': currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Patient',
                            'patient_email': currentUserEmail,
                            'doctor_name': widget.doctorName ?? '',
                            'doctor_id': widget.doctorId ?? '',
                            'doctor_uid': widget.doctorId ?? '',
                            'appointment_type': _selectedPrestations.isNotEmpty ? _selectedPrestations.first['title'] : (selectedType ?? 'Consultation'),
                            'consult_mode': consultMode,
                            'day': selectedDay,
                            'time_slot': selectedSlot,
                            'status': 'pending', // ── Premier statut obligatoirement en attente ──
                            'selected_prestations': _selectedPrestations.map((p) => p['title']).toList(),
                            'prestations_details': _selectedPrestations,
                            'clinic_id': widget.clinicId ?? '',
                            'clinic_uid': widget.clinicId ?? '',
                            'clinic_name': widget.clinicName ?? '',
                            if (_selectedServiceId != null) 'service_id': _selectedServiceId,
                            if (_selectedServiceId != null) 'service_name': _selectedServiceName,
                            'is_doctor_view': widget.isDoctorView ?? false,
                            'has_medical_record': _hasMedicalRecord,
                            'symptoms': _symptomsController.text.trim(),
                            'appointment_cause': _causeController.text.trim(),
                            'import_full_history': _shareExistingRecord,
                            'medical_documents': _attachedDocuments,
                            if (totalPrice > 0) 'total_price': totalPrice,
                            'deposit_amount': depositAmount,
                            if (totalPrice > 0) 'remaining_amount': totalPrice - depositAmount,
                            'payment_status': depositAmount > 0 ? 'to_pay_deposit' : 'to_pay_on_site',
                            'appointment_date': Timestamp.fromDate(apptDate),
                            'date_key': SlotCounterService.dateKey(apptDate),
                            'slot_key': slotKey,
                            'created_at': FieldValue.serverTimestamp(),
                            'updated_at': FieldValue.serverTimestamp(),
                          });

                          // La demande existe : on y enregistre l'acompte (sinon il reste à payer dans « Mes rendez-vous »).
                          var depositPaid = false;
                          if (depositPhone != null) {
                            try {
                              await apptRef.update({
                                'payment_status': 'deposit_paid_30',
                                'momo_simulated': true,
                                'momo_number': depositPhone,
                                'updated_at': FieldValue.serverTimestamp(),
                              });
                              depositPaid = true;
                            } catch (e) {
                              debugPrint('Acompte non enregistré : $e');
                            }
                          }
                          final depositText = depositPaid
                              ? 'acompte de $depositAmount FCFA payé (TEST)'
                              : depositAmount > 0
                                  ? 'acompte de $depositAmount FCFA à régler dans « Mes rendez-vous »'
                                  : 'paiement sur place';

                          // ── Notifications en temps réel pour Patient & Médecin ──
                          final patientName = currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Patient';
                          final docName = widget.doctorName ?? 'Médecin';

                          // Notification pour le Patient
                          await NotificationService.sendNotification(
                            recipientUid: currentUserUid,
                            title: '📅 Demande de rendez-vous transmise',
                            message: _isClinic
                                ? 'Votre demande à ${widget.clinicName ?? "l\'établissement"} (service $_selectedServiceName) '
                                    'pour le $selectedDay à $selectedSlot a bien été envoyée. Paiement sur place.'
                                : 'Votre demande avec le Dr. $docName pour le $selectedDay ${apptDate.day}/${apptDate.month} à $selectedSlot a bien été envoyée : $depositText, solde de ${(totalPrice - depositAmount).round()} FCFA sur place.',
                            type: 'appointment',
                          );

                          if ((widget.clinicId ?? '').isNotEmpty) {
                            await NotificationService.sendNotification(
                              recipientUid: widget.clinicId!,
                              title: '📅 Nouveau rendez-vous — $_selectedServiceName',
                              message: '$patientName a pris rendez-vous le $selectedDay à $selectedSlot '
                                  'pour le service $_selectedServiceName.',
                              type: 'appointment',
                            );
                          }

                          // Notification pour le Médecin
                          if (widget.doctorId != null && widget.doctorId!.isNotEmpty) {
                            await NotificationService.sendNotification(
                              recipientUid: widget.doctorId!,
                              title: '🔔 Nouvelle demande de rendez-vous',
                              message: '$patientName a sollicité un rendez-vous le $selectedDay à $selectedSlot ($depositText). Veuillez valider ou reporter.',
                              type: 'appointment',
                            );
                          }

                          // ── Succès ─────────────────────────────────────
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Row(
                                  children: [
                                    Icon(Icons.hourglass_top_rounded,
                                        color: Colors.white, size: 20),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Demande envoyée — $depositText',
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ],
                                ),
                                backgroundColor: Color(0xFF007560),
                                behavior: SnackBarBehavior.floating,
                                margin: EdgeInsets.all(16),
                                duration: Duration(seconds: 4),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            );
                            Navigator.pop(context);
                            context.pushNamed(HomeHubWidget.routeName);
                          }
                        } catch (e) {
                          if (context.mounted) {
                            safeSetState(() {
                              _validationError = 'Erreur : $e';
                            });
                          }
                        }
                      },
                      child: Container(
                        width: double.infinity,
                        height: 52.0,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF007560), Color(0xFF007560)],
                            stops: [0.0, 1.0],
                            begin: AlignmentDirectional(1.0, -1.0),
                            end: AlignmentDirectional(-1.0, 1.0),
                          ),
                          borderRadius: BorderRadius.circular(14.0),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x220F5C4D),
                              blurRadius: 10.0,
                              offset: Offset(0.0, 4.0),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.max,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(child: Text(
                              _isClinic
                                  ? 'Envoyer ma demande'
                                  : momoSimulation
                                  ? 'Payer l\'acompte (${(_calculateTotalPrice() * 0.3).round()} FCFA) et confirmer'
                                  : 'Confirmer le Rendez-vous',
                              style: FlutterFlowTheme.of(context)
                                  .labelSmall
                                  .override(
                                    font: GoogleFonts.outfit(
                                      fontWeight: FontWeight.w600,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .labelSmall
                                          .fontStyle,
                                    ),
                                    color: FlutterFlowTheme.of(context)
                                        .secondaryBackground,
                                    fontSize: 14.0,
                                    letterSpacing: 0.0,
                                    fontWeight: FontWeight.w600,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .labelSmall
                                        .fontStyle,
                                    lineHeight: 1.3,
                                  ),
                            )),
                            Icon(
                              Icons.verified_outlined,
                              color: Colors.white,
                              size: 20.0,
                            ),
                          ].divide(SizedBox(width: 10.0)),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: MediaQuery.of(context).padding.bottom + 36.0),
                ].divide(SizedBox(height: 10.0)),
              ),
            ),
            ),
          ),
        ),
      ),
    );
  }

  /// Prestation choisie sur la fiche du médecin : titre, durée et prix.
  Widget _buildChosenPrestation() {
    final theme = FlutterFlowTheme.of(context);
    final p = _selectedPrestations.first;
    final isExam = p['type'].toString().toLowerCase().contains('exam');
    final duration = (p['duration'] ?? '').toString();
    final price = (p['price'] ?? '').toString();
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: theme.alternate))),
      child: Row(
        children: [
          Icon(isExam ? Icons.biotech_outlined : Icons.medical_services_outlined,
              size: 20, color: const Color(0xFF007560)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p['title'].toString(),
                    style: GoogleFonts.outfit(fontSize: 14.5, fontWeight: FontWeight.w700, color: theme.primaryText)),
                Text('${isExam ? 'Examen' : 'Service'}${duration.isNotEmpty ? ' · $duration' : ''}',
                    style: GoogleFonts.outfit(fontSize: 12, color: theme.secondaryText)),
              ],
            ),
          ),
          if (price.isNotEmpty)
            Text(price.contains('FCFA') ? price : '$price FCFA',
                style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w700, color: const Color(0xFF007560))),
        ],
      ),
    );
  }

  /// Trois modes : téléconsultation, le médecin se déplace (domicile), le patient se déplace (cabinet).
  String get _consultMode {
    if (_model.domicileValue == true) return 'domicile';
    if (_model.teleconsultValue1 == true) return 'teleconsultation';
    return 'cabinet';
  }

  Widget _buildConsultModeOptions() {
    final theme = FlutterFlowTheme.of(context);
    const accent = Color(0xFF007560);
    Widget option(String mode, IconData icon, String title, String subtitle) {
      final selected = _consultMode == mode;
      return InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => safeSetState(() {
          _model.teleconsultValue1 = mode == 'teleconsultation';
          _model.domicileValue = mode == 'domicile';
        }),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: selected ? accent : theme.alternate, width: selected ? 1.5 : 1),
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: selected ? accent : theme.secondaryText),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: GoogleFonts.outfit(
                            fontSize: 13.5, fontWeight: FontWeight.w600, color: theme.primaryText)),
                    Text(subtitle, style: GoogleFonts.outfit(fontSize: 11.5, color: theme.secondaryText)),
                  ],
                ),
              ),
              if ((widget.doctorId ?? '').isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    doctorFee(_doctorFees, mode) == null ? '' : '${doctorFee(_doctorFees, mode)} FCFA',
                    style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.bold, color: accent),
                  ),
                ),
              Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                  size: 20, color: selected ? accent : theme.secondaryText),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        option('cabinet', Icons.local_hospital_outlined, 'Au cabinet', 'Je me rends chez le médecin'),
        const SizedBox(height: 8),
        option('domicile', Icons.home_outlined, 'À domicile', 'Le médecin vient chez moi'),
        const SizedBox(height: 8),
        option('teleconsultation', Icons.videocam_outlined, 'Téléconsultation', 'Consultation en vidéo'),
        const SizedBox(height: 8),
        Text(
          'Prix : ${_calculateTotalPrice().round()} FCFA — acompte (30 %) : ${(_calculateTotalPrice() * 0.3).round()} FCFA'
          '${(widget.doctorId ?? '').isNotEmpty && doctorFee(_doctorFees, _consultMode) == null ? '\n(tarif non renseigné par le médecin : prix par défaut)' : ''}',
          style: GoogleFonts.outfit(fontSize: 12.5, fontWeight: FontWeight.w600, color: accent),
        ),
      ],
    );
  }

  /// Services médicaux de la clinique (l'accueil et la caisse ne reçoivent pas de rendez-vous).
  Widget _buildClinicServicePicker() {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(0.0, 20.0, 0.0, 0.0),
      child: StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
        stream: bookableClinicServices(widget.clinicId!),
        builder: (context, snap) {
          final services = snap.data ?? [];
          if (_serviceLocked && (_selectedServiceId ?? '').isNotEmpty) {
            return Container(
              padding: const EdgeInsets.symmetric(vertical: 4),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: FlutterFlowTheme.of(context).alternate)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.medical_services_rounded, color: Color(0xFF007560), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _selectedServiceName.isEmpty ? 'Service' : _selectedServiceName,
                      style: GoogleFonts.outfit(
                          fontSize: 14.5, fontWeight: FontWeight.w700, color: const Color(0xFF007560)),
                    ),
                  ),
                  TextButton3D(
                    onPressed: () => safeSetState(() => _serviceLocked = false),
                    child: Text('Changer', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Service de la clinique',
                style: GoogleFonts.outfit(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: FlutterFlowTheme.of(context).primaryText,
                ),
              ),
              const SizedBox(height: 10),
              if (!snap.hasData)
                const Center(child: CircularProgressIndicator(strokeWidth: 2.2))
              else if (services.isEmpty)
                Text(
                  'Cette clinique n\'a pas encore publié ses services.',
                  style: GoogleFonts.outfit(fontSize: 12.5, color: Colors.red.shade700),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: services.map((s) {
                    final name = (s.data()['name'] ?? 'Service').toString();
                    final selected = _selectedServiceId == s.id;
                    return ChoiceChip(
                      label: Text(name, style: GoogleFonts.outfit(fontSize: 13)),
                      selected: selected,
                      selectedColor: const Color(0xFF007560).withValues(alpha: 0.18),
                      onSelected: (_) => safeSetState(() {
                        _selectedServiceId = s.id;
                        _selectedServiceName = name;
                        _validationError = null;
                      }),
                    );
                  }).toList(),
                ),
            ],
          );
        },
      ),
    );
  }

  // ── Section Dossier Médical & Antécédents ──────────────────────────────────
    // ── Section dynamique des Examens & Prestations (Firestore) ─────────────
  Widget _buildDynamicPrestationsSection() {
    final clinicId = widget.clinicId ?? '';

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('prestations').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 20.0),
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.2),
              ),
            ),
          );
        }

        List<QueryDocumentSnapshot<Map<String, dynamic>>> allDocs = [];
        if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
          allDocs = snapshot.data!.docs.where((doc) {
            final data = doc.data();
            final pClinicId = (data['clinic_uid'] ??
                    data['clinic_id'] ??
                    data['clinicId'] ??
                    '')
                .toString();
            if (clinicId.isNotEmpty) {
              return pClinicId == clinicId;
            }
            return true;
          }).toList();
        }

        // Filtre ChoiceChips optionnel ('Radio', 'Echographie', 'IRM', 'ECG', 'Analyse', 'Scanner')
        final filterType = _model.typeValue?.trim().toLowerCase();
        if (filterType != null && filterType.isNotEmpty) {
          final filtered = allDocs.where((d) {
            final t = (d.data()['title'] ?? '').toString().toLowerCase();
            final desc = (d.data()['desc'] ?? '').toString().toLowerCase();
            final type = (d.data()['type'] ?? '').toString().toLowerCase();
            return t.contains(filterType) || desc.contains(filterType) || type.contains(filterType);
          }).toList();
          if (filtered.isNotEmpty) {
            allDocs = filtered;
          }
        }

        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(0.0, 20.0, 0.0, 0.0),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: FlutterFlowTheme.of(context).secondaryBackground,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(
                color: FlutterFlowTheme.of(context).alternate,
              ),
            ),
            child: Padding(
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
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: const Color(0xFF007560).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.science_rounded, color: Color(0xFF007560), size: 19),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Examens & Analyses disponibles',
                                style: GoogleFonts.outfit(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: FlutterFlowTheme.of(context).primaryText,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      if (_selectedPrestationIds.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
                          decoration: BoxDecoration(
                            color: const Color(0xFF007560),
                            borderRadius: BorderRadius.circular(20.0),
                          ),
                          child: Text(
                            '${_selectedPrestationIds.length} sélectionné(s)',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 11.0,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14.0),

                  if (allDocs.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 16.0),
                      decoration: BoxDecoration(
                        color: FlutterFlowTheme.of(context).primaryBackground,
                        borderRadius: BorderRadius.circular(12.0),
                        border: Border.all(
                          color: FlutterFlowTheme.of(context).alternate.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(Icons.biotech_outlined, size: 36.0, color: FlutterFlowTheme.of(context).secondaryText),
                          const SizedBox(height: 8.0),
                          Text(
                            'Aucun examen configuré pour cette clinique',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.w600,
                              fontSize: 13.0,
                              color: FlutterFlowTheme.of(context).primaryText,
                            ),
                          ),
                          const SizedBox(height: 4.0),
                          Text(
                            'Les examens et analyses s\'afficheront ici dès que la clinique les aura ajoutés.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.outfit(
                              fontSize: 11.0,
                              color: FlutterFlowTheme.of(context).secondaryText,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Column(
                      children: allDocs.map((doc) {
                        final data = doc.data();
                        final docId = doc.id;
                        final title = (data['title'] ?? data['name'] ?? 'Examen').toString();
                        final price = (data['price'] ?? '0').toString();
                        final duration = (data['duration'] ?? '').toString();
                        final desc = (data['desc'] ?? data['description'] ?? '').toString();
                        final type = (data['type'] ?? 'examen').toString().toLowerCase();
                        final isSelected = _selectedPrestationIds.contains(docId);

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10.0),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF007560).withValues(alpha: 0.06)
                                : FlutterFlowTheme.of(context).primaryBackground,
                            borderRadius: BorderRadius.circular(10.0),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF007560)
                                  : FlutterFlowTheme.of(context).alternate,
                              width: isSelected ? 1.5 : 1.0,
                            ),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10.0),
                            onTap: () {
                              safeSetState(() {
                                if (isSelected) {
                                  _selectedPrestationIds.remove(docId);
                                  _selectedPrestations.removeWhere((p) => p['id'] == docId);
                                } else {
                                  _selectedPrestationIds.add(docId);
                                  _selectedPrestations.add({
                                    'id': docId,
                                    'title': title,
                                    'price': price,
                                    'duration': duration,
                                    'desc': desc,
                                    'type': type,
                                  });
                                }
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
                              child: Row(
                                children: [
                                  Container(
                                    width: 32.0,
                                    height: 32.0,
                                    decoration: BoxDecoration(
                                      color: type == 'examen'
                                          ? const Color(0xFF007560).withValues(alpha: 0.12)
                                          : const Color(0xFF007560).withValues(alpha: 0.12),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      type == 'examen' ? Icons.biotech_rounded : Icons.medical_services_rounded,
                                      color: type == 'examen' ? const Color(0xFF007560) : const Color(0xFF007560),
                                      size: 17.0,
                                    ),
                                  ),
                                  const SizedBox(width: 12.0),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          title,
                                          style: GoogleFonts.outfit(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13.0,
                                            color: FlutterFlowTheme.of(context).primaryText,
                                          ),
                                        ),
                                        if (desc.isNotEmpty || duration.isNotEmpty) ...[
                                          const SizedBox(height: 2.0),
                                          Text(
                                            [if (duration.isNotEmpty) duration, if (desc.isNotEmpty) desc].join(' • '),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.outfit(
                                              fontSize: 10.5,
                                              color: FlutterFlowTheme.of(context).secondaryText,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10.0),
                                  Text(
                                    price.contains('FCFA') ? price : '$price FCFA',
                                    style: GoogleFonts.outfit(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13.0,
                                      color: const Color(0xFF007560),
                                    ),
                                  ),
                                  const SizedBox(width: 8.0),
                                  Checkbox(
                                    value: isSelected,
                                    activeColor: const Color(0xFF007560),
                                    checkColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4.0),
                                    ),
                                    onChanged: (val) {
                                      safeSetState(() {
                                        if (isSelected) {
                                          _selectedPrestationIds.remove(docId);
                                          _selectedPrestations.removeWhere((p) => p['id'] == docId);
                                        } else {
                                          _selectedPrestationIds.add(docId);
                                          _selectedPrestations.add({
                                            'id': docId,
                                            'title': title,
                                            'price': price,
                                            'duration': duration,
                                            'desc': desc,
                                            'type': type,
                                          });
                                        }
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                  if (_selectedPrestations.isNotEmpty) ...[
                    const SizedBox(height: 12.0),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4F5F5),
                        borderRadius: BorderRadius.circular(10.0),
                        border: Border.all(color: const Color(0xFF007560).withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total examens sélectionnés :',
                            style: GoogleFonts.outfit(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF1C2B42),
                            ),
                          ),
                          Text(
                            '${_calculateTotalPrice().toStringAsFixed(0)} FCFA',
                            style: GoogleFonts.outfit(
                              fontSize: 14.0,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF007560),
                            ),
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
      },
    );
  }

  Widget _buildMedicalRecordSection(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: FlutterFlowTheme.of(context).alternate)),
      ),
      child: Padding(
        padding: EdgeInsets.only(top: 18.0, bottom: 4.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.folder_shared_outlined, color: Color(0xFF007560), size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DOSSIER MÉDICAL & ANTÉCÉDENTS',
                        style: GoogleFonts.outfit(
                          fontSize: 13.0,
                          fontWeight: FontWeight.bold,
                          color: FlutterFlowTheme.of(context).primaryText,
                        ),
                      ),
                      Text(
                        _isClinic
                            ? 'Pour préparer votre accueil par l\'établissement'
                            : 'Pour l\'analyse préalable de vos antécédents par le praticien',
                        style: GoogleFonts.outfit(
                          fontSize: 11.0,
                          color: FlutterFlowTheme.of(context).secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 14),

            // ── Sélecteur de situation ──
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _hasMedicalRecord = true),
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                      decoration: BoxDecoration(
                        color: _hasMedicalRecord
                            ? Color(0xFF007560)
                            : FlutterFlowTheme.of(context).primaryBackground,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _hasMedicalRecord ? Color(0xFF007560) : FlutterFlowTheme.of(context).alternate,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.folder_open_rounded,
                            color: _hasMedicalRecord ? Colors.white : Color(0xFF007560),
                            size: 20,
                          ),
                          SizedBox(height: 4),
                          Text(
                            'J\'ai un dossier médical',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.outfit(
                              fontSize: 11.0,
                              fontWeight: _hasMedicalRecord ? FontWeight.bold : FontWeight.w500,
                              color: _hasMedicalRecord ? Colors.white : FlutterFlowTheme.of(context).primaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _hasMedicalRecord = false),
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                      decoration: BoxDecoration(
                        color: !_hasMedicalRecord
                            ? Color(0xFF007560)
                            : FlutterFlowTheme.of(context).primaryBackground,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: !_hasMedicalRecord ? Color(0xFF007560) : FlutterFlowTheme.of(context).alternate,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.edit_note_rounded,
                            color: !_hasMedicalRecord ? Colors.white : Color(0xFF007560),
                            size: 20,
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Nouveau dossier (1ère fois)',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.outfit(
                              fontSize: 11.0,
                              fontWeight: !_hasMedicalRecord ? FontWeight.bold : FontWeight.w500,
                              color: !_hasMedicalRecord ? Colors.white : FlutterFlowTheme.of(context).primaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 14),

            if (_hasMedicalRecord) ...[
              // Option 1 : Patient avec dossier médical existant
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Color(0xFF007560).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Color(0xFF007560).withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.sync_alt, color: Color(0xFF007560), size: 24),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Importer mes documents antérieurs',
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: FlutterFlowTheme.of(context).primaryText,
                            ),
                          ),
                          Text(
                            'Permet au médecin d\'analyser vos antécédents et votre historique avant la consultation.',
                            style: GoogleFonts.outfit(
                              fontSize: 10.5,
                              color: FlutterFlowTheme.of(context).secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _shareExistingRecord,
                      activeColor: Color(0xFF007560),
                      onChanged: (val) => setState(() => _shareExistingRecord = val),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 12),
            ] else ...[
              // Option 2 : Patient sans dossier médical préalable (Obligatoire)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Color(0xFF007560), size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Renseignements obligatoires pour une première consultation sans dossier :',
                        style: GoogleFonts.outfit(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF007560),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 12),
              // Champ 1: Symptômes actuels
              Text(
                'Signes & symptômes actuels *',
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: FlutterFlowTheme.of(context).primaryText,
                ),
              ),
              SizedBox(height: 6),
              Field3D(child: TextFormField(
                controller: _symptomsController,
                maxLines: 2,
                style: GoogleFonts.outfit(fontSize: 12.5),
                decoration: InputDecoration(
                  hintText: 'Ex: Toux sèche depuis 4 jours, fièvre à 38.5°C, céphalées...',
                  hintStyle: GoogleFonts.outfit(fontSize: 11.5, color: Colors.grey.shade500),
                  prefixIcon: Icon(Icons.healing_outlined, color: Color(0xFF007560), size: 20),
                  filled: true,
                  fillColor: FlutterFlowTheme.of(context).primaryBackground,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: FlutterFlowTheme.of(context).alternate),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: Color(0xFF007560), width: 1.5),
                  ),
                ),
              )),
              SizedBox(height: 12),
              // Champ 2: Cause principale
              Text(
                'Cause principale du rendez-vous *',
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: FlutterFlowTheme.of(context).primaryText,
                ),
              ),
              SizedBox(height: 6),
              Field3D(child: TextFormField(
                controller: _causeController,
                maxLines: 2,
                style: GoogleFonts.outfit(fontSize: 12.5),
                decoration: InputDecoration(
                  hintText: 'Ex: Suspicion bronchite aiguë, avis d\'expert ou renouvellement...',
                  hintStyle: GoogleFonts.outfit(fontSize: 11.5, color: Colors.grey.shade500),
                  prefixIcon: Icon(Icons.help_outline, color: Color(0xFF007560), size: 20),
                  filled: true,
                  fillColor: FlutterFlowTheme.of(context).primaryBackground,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: FlutterFlowTheme.of(context).alternate),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: Color(0xFF007560), width: 1.5),
                  ),
                ),
              )),
              SizedBox(height: 14),
            ],

            // ── Section Pièces et Documents (Classés par date et par catégorie) ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Pièces du dossier (${_attachedDocuments.length})',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: FlutterFlowTheme.of(context).primaryText,
                  ),
                ),
                TextButton3D.icon(
                  onPressed: () => _showAddDocumentDialog(context),
                  icon: Icon(Icons.add_circle_outline, size: 16, color: Color(0xFF007560)),
                  label: Text(
                    'Ajouter une pièce',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF007560),
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
            if (_attachedDocuments.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  'Aucun document joint. Vous pouvez ajouter des comptes-rendus, résultats d\'examens ou ordonnances antérieures.',
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    color: FlutterFlowTheme.of(context).secondaryText,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              )
            else
              Column(
                children: _attachedDocuments.map((doc) {
                  final cat = doc['category'] as String? ?? 'Examen';
                  final isReport = cat.contains('Compte-rendu');
                  final isBio = cat.contains('biologiques') || cat.contains('imagerie');
                  final badgeColor = isReport
                      ? Color(0xFF007560)
                      : (isBio ? Color(0xFF007560) : Color(0xFF007560));
                  final isConfirmed = doc['status'] == 'Confirmé';

                  return Container(
                    margin: EdgeInsets.only(bottom: 8),
                    padding: EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: FlutterFlowTheme.of(context).primaryBackground,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: FlutterFlowTheme.of(context).alternate),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          padding: EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: badgeColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            isReport
                                ? Icons.description_outlined
                                : (isBio ? Icons.biotech_outlined : Icons.medication_outlined),
                            color: badgeColor,
                            size: 18,
                          ),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      doc['title'] ?? 'Document',
                                      style: GoogleFonts.outfit(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: FlutterFlowTheme.of(context).primaryText,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: isConfirmed
                                          ? Color(0xFF007560).withOpacity(0.15)
                                          : Color(0xFFE67E22).withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      doc['status'] ?? 'Confirmé',
                                      style: GoogleFonts.outfit(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.bold,
                                        color: isConfirmed ? Color(0xFF007560) : Color(0xFFE67E22),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 3),
                              Row(
                                children: [
                                  Text(
                                    doc['date'] ?? '',
                                    style: GoogleFonts.outfit(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF007560),
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      (doc['doctor_name'] != null && doc['doctor_name'].toString().isNotEmpty)
                                          ? '${doc['doctor_name']} • $cat'
                                          : cat,
                                      style: GoogleFonts.outfit(
                                        fontSize: 10,
                                        color: FlutterFlowTheme.of(context).secondaryText,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        IconButton3D(
                          icon: Icon(Icons.delete_outline, size: 18, color: Colors.red.shade400),
                          onPressed: () {
                            setState(() {
                              _attachedDocuments.remove(doc);
                            });
                          },
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  // ── Récupération de l'ensemble des documents médicaux existants du patient ──
  Future<List<Map<String, dynamic>>> _fetchPatientExistingDocuments() async {
    final uid = currentUserUid;
    if (uid.isEmpty) return [];

    final List<Map<String, dynamic>> items = [];
    final Set<String> seenKeys = {};

    try {
      // 1. Ordonnances du patient
      final prescQuery = await FirebaseFirestore.instance
          .collection('prescriptions')
          .where('patient_uid', isEqualTo: uid)
          .get();

      for (var doc in prescQuery.docs) {
        final d = doc.data();
        final docName = (d['doctor_name'] as String?)?.trim() ?? 'Médecin traitant';
        final spec = (d['doctor_specialty'] as String?)?.trim() ?? '';
        final meds = d['medications'] as List?;
        String medSummary = '';
        if (meds != null && meds.isNotEmpty) {
          medSummary = meds
              .take(3)
              .map((m) => m is Map ? (m['name'] ?? m['medicament'] ?? '').toString() : m.toString())
              .where((s) => s.isNotEmpty)
              .join(', ');
        }
        final createdAt = (d['created_at'] as Timestamp?)?.toDate() ?? DateTime.now();
        final dateStr =
            '${createdAt.day.toString().padLeft(2, '0')}/${createdAt.month.toString().padLeft(2, '0')}/${createdAt.year}';
        final title = medSummary.isNotEmpty ? 'Ordonnance : $medSummary' : 'Ordonnance médicale';

        final key = 'presc_${doc.id}';
        if (!seenKeys.contains(key)) {
          seenKeys.add(key);
          items.add({
            'id': key,
            'source_id': doc.id,
            'title': title,
            'category': 'Ordonnances et suivis de traitements',
            'date': dateStr,
            'iso_date': createdAt.toIso8601String(),
            'status': 'Confirmé',
            'doctor_name': spec.isNotEmpty ? '$docName ($spec)' : docName,
            'source': 'prescription',
            'timestamp': createdAt.millisecondsSinceEpoch,
          });
        }
      }
    } catch (e) {
      debugPrint('Erreur fetch prescriptions: $e');
    }

    try {
      // 2. Rendez-vous antérieurs et pièces déjà transmises
      final apptQuery = await FirebaseFirestore.instance
          .collection('appointments')
          .where('patient_id', isEqualTo: uid)
          .get();

      for (var doc in apptQuery.docs) {
        final d = doc.data();
        final docName = (d['doctor_name'] as String?)?.trim() ?? '';
        final createdAt = (d['created_at'] as Timestamp?)?.toDate() ??
            (d['date'] as Timestamp?)?.toDate() ??
            DateTime.now();
        final dateStr =
            '${createdAt.day.toString().padLeft(2, '0')}/${createdAt.month.toString().padLeft(2, '0')}/${createdAt.year}';

        // Documents médicaux précédemment joints
        final rawDocs = d['medical_documents'] as List?;
        if (rawDocs != null) {
          for (var p in rawDocs) {
            if (p is Map) {
              final t = (p['title'] as String?) ?? 'Document';
              final cat = (p['category'] as String?) ?? 'Comptes-rendus de consultation et d\'hospitalisation';
              final pDate = (p['date'] as String?) ?? dateStr;
              final key = 'prev_doc_${doc.id}_$t';
              if (!seenKeys.contains(key)) {
                seenKeys.add(key);
                items.add({
                  'id': key,
                  'source_id': doc.id,
                  'title': t,
                  'category': cat,
                  'date': pDate,
                  'iso_date': p['iso_date'] ?? createdAt.toIso8601String(),
                  'status': p['status'] ?? 'Confirmé',
                  'doctor_name': p['doctor_name'] ?? docName,
                  'source': 'appointment_doc',
                  'timestamp': p['timestamp'] ?? createdAt.millisecondsSinceEpoch,
                });
              }
            }
          }
        }

        // Si l'ancien rendez-vous a un compte-rendu ou une conclusion médicale
        final report = (d['doctor_notes'] as String?) ??
            (d['consultation_report'] as String?) ??
            (d['conclusion'] as String?) ??
            '';
        if (report.isNotEmpty) {
          final key = 'report_${doc.id}';
          if (!seenKeys.contains(key)) {
            seenKeys.add(key);
            items.add({
              'id': key,
              'source_id': doc.id,
              'title':
                  'Compte-rendu de consultation : ${report.length > 35 ? report.substring(0, 35) + "..." : report}',
              'category': 'Comptes-rendus de consultation et d\'hospitalisation',
              'date': dateStr,
              'iso_date': createdAt.toIso8601String(),
              'status': 'Confirmé',
              'doctor_name': docName.isNotEmpty ? docName : 'Praticien Allô Docteur',
              'source': 'consultation_report',
              'timestamp': createdAt.millisecondsSinceEpoch,
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Erreur fetch appointments: $e');
    }

    try {
      // 3. Examens et analyses de laboratoire
      final labQuery = await FirebaseFirestore.instance
          .collection('lab_orders')
          .where('patient_uid', isEqualTo: uid)
          .get();

      // Seuls les examens validés par le laboratoire.
      for (var doc in labQuery.docs.where((x) => (x.data()['status'] ?? '') == 'done')) {
        final d = doc.data();
        final testName = (d['exam_name'] as String?) ?? (d['test_name'] as String?) ?? 'Bilan biologique';
        final clinic = (d['clinic_name'] as String?) ?? 'Laboratoire d\'analyses';
        final createdAt = (d['created_at'] as Timestamp?)?.toDate() ?? DateTime.now();
        final dateStr =
            '${createdAt.day.toString().padLeft(2, '0')}/${createdAt.month.toString().padLeft(2, '0')}/${createdAt.year}';
        final key = 'lab_${doc.id}';
        if (!seenKeys.contains(key)) {
          seenKeys.add(key);
          items.add({
            'id': key,
            'source_id': doc.id,
            'title': testName,
            'category': 'Résultats d\'examens biologiques et d\'imagerie',
            'date': dateStr,
            'iso_date': createdAt.toIso8601String(),
            'status': 'Confirmé',
            'doctor_name': clinic,
            'source': 'lab_result',
            'timestamp': createdAt.millisecondsSinceEpoch,
          });
        }
      }
    } catch (e) {
      debugPrint('Erreur fetch lab_results: $e');
    }

    // Tri par date décroissante
    items.sort((a, b) {
      final int tA = a['timestamp'] as int? ?? 0;
      final int tB = b['timestamp'] as int? ?? 0;
      return tB.compareTo(tA);
    });

    return items;
  }

  // ── Modal d'Ajout d'une Pièce au Dossier (Mes documents reçus + Nouveau) ───
  void _showAddDocumentDialog(BuildContext context) {
    showModalBottomSheet3D(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) => _AddMedicalDocumentSheet(
        attachedDocuments: _attachedDocuments,
        onDocumentsChanged: () {
          setState(() {});
        },
        fetchExistingDocuments: _fetchPatientExistingDocuments,
      ),
    );
  }
}

/// Feuille modale complète avec sélection des documents reçus des médecins/cliniques
/// et création manuelle de nouvelles pièces.
class _AddMedicalDocumentSheet extends StatefulWidget {
  const _AddMedicalDocumentSheet({
    required this.attachedDocuments,
    required this.onDocumentsChanged,
    required this.fetchExistingDocuments,
  });

  final List<Map<String, dynamic>> attachedDocuments;
  final VoidCallback onDocumentsChanged;
  final Future<List<Map<String, dynamic>>> Function() fetchExistingDocuments;

  @override
  State<_AddMedicalDocumentSheet> createState() => _AddMedicalDocumentSheetState();
}

class _AddMedicalDocumentSheetState extends State<_AddMedicalDocumentSheet> {
  final TextEditingController _titleCtrl = TextEditingController();
  String _category = 'Comptes-rendus de consultation et d\'hospitalisation';
  String _docStatus = 'Confirmé';
  DateTime _docDate = DateTime.now();

  String _filter = 'all'; // all, prescriptions, reports, lab
  List<Map<String, dynamic>>? _loadedDocs;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDocs();
  }

  Future<void> _loadDocs() async {
    try {
      final docs = await widget.fetchExistingDocuments();
      if (mounted) {
        setState(() {
          _loadedDocs = docs;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadedDocs = [];
          _isLoading = false;
        });
      }
    }
  }

  bool _isDocumentAttached(Map<String, dynamic> doc) {
    return widget.attachedDocuments.any((a) {
      if (a['id'] != null && doc['id'] != null) return a['id'] == doc['id'];
      return a['title'] == doc['title'] && a['date'] == doc['date'];
    });
  }

  void _toggleDocumentAttachment(Map<String, dynamic> doc) {
    setState(() {
      final index = widget.attachedDocuments.indexWhere((a) {
        if (a['id'] != null && doc['id'] != null) return a['id'] == doc['id'];
        return a['title'] == doc['title'] && a['date'] == doc['date'];
      });

      if (index >= 0) {
        widget.attachedDocuments.removeAt(index);
      } else {
        widget.attachedDocuments.add(Map<String, dynamic>.from(doc));
        widget.attachedDocuments.sort((a, b) {
          final int tA = a['timestamp'] as int? ?? 0;
          final int tB = b['timestamp'] as int? ?? 0;
          return tB.compareTo(tA);
        });
      }
    });
    widget.onDocumentsChanged();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return DefaultTabController(
      length: 2,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Barre supérieure
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF007560).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.folder_shared_rounded, color: Color(0xFF007560), size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pièces du dossier médical',
                          style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF1C2B42)),
                        ),
                        Text(
                          'Joignez vos documents antérieurs ou créez-en un nouveau',
                          style: GoogleFonts.outfit(fontSize: 11.5, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  IconButton3D(
                    icon: const Icon(Icons.close_rounded, color: Colors.grey),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Onglets de navigation
            Container(
              color: const Color(0xFFF8FAFC),
              child: TabBar(
                indicatorColor: const Color(0xFF007560),
                indicatorWeight: 3,
                labelColor: const Color(0xFF007560),
                unselectedLabelColor: Colors.grey.shade600,
                labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13),
                unselectedLabelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w500, fontSize: 13),
                tabs: [
                  Tab(
                    icon: const Icon(Icons.inventory_2_outlined, size: 18),
                    text: 'Mes documents reçus (${_loadedDocs?.length ?? 0})',
                  ),
                  const Tab(
                    icon: Icon(Icons.note_add_outlined, size: 18),
                    text: 'Nouveau / Importer',
                  ),
                ],
              ),
            ),

            // Contenu des onglets
            Expanded(
              child: TabBarView(
                children: [
                  // Onglet 1 : Anciens documents reçus de médecins / cliniques
                  _buildExistingDocsTab(),

                  // Onglet 2 : Création manuelle d'une nouvelle pièce
                  _buildManualAddTab(bottomInset),
                ],
              ),
            ),

            // Barre d'action fixe en bas
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, -3)),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${widget.attachedDocuments.length} document${widget.attachedDocuments.length > 1 ? "s" : ""} joint${widget.attachedDocuments.length > 1 ? "s" : ""}',
                        style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600, color: const Color(0xFF1C2B42)),
                      ),
                    ),
                    ElevatedButton3D(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF007560),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: Text('Terminé', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExistingDocsTab() {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(30.0),
          child: CircularProgressIndicator(color: Color(0xFF007560)),
        ),
      );
    }

    final docs = _loadedDocs ?? [];
    if (docs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.folder_open_outlined, size: 42, color: Colors.grey.shade400),
              ),
              const SizedBox(height: 14),
              Text(
                'Aucun document antérieur',
                style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.grey.shade800),
              ),
              const SizedBox(height: 6),
              Text(
                'Les ordonnances et comptes-rendus prescrits par vos médecins ou cliniques apparaîtront ici.',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      );
    }

    // Filtrage
    final filtered = docs.where((doc) {
      if (_filter == 'prescriptions') return doc['category'] == 'Ordonnances et suivis de traitements';
      if (_filter == 'reports') return doc['category'] == 'Comptes-rendus de consultation et d\'hospitalisation';
      if (_filter == 'lab') return doc['category'] == 'Résultats d\'examens biologiques et d\'imagerie';
      return true;
    }).toList();

    return Column(
      children: [
        // Filtres par type
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              _buildFilterChip('all', 'Tous (${docs.length})'),
              const SizedBox(width: 8),
              _buildFilterChip('prescriptions', '💊 Ordonnances'),
              const SizedBox(width: 8),
              _buildFilterChip('reports', '📋 Comptes-rendus'),
              const SizedBox(width: 8),
              _buildFilterChip('lab', '🧪 Bilans / Imagerie'),
            ],
          ),
        ),
        const Divider(height: 1),

        // Liste des documents
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    'Aucun document dans cette catégorie',
                    style: GoogleFonts.outfit(fontSize: 13, color: Colors.grey.shade600),
                  ),
                )
              : ListView3D.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (ctx, index) {
                    final item = filtered[index];
                    final attached = _isDocumentAttached(item);
                    final cat = item['category'] as String? ?? '';
                    final isPresc = cat.contains('Ordonnances');
                    final isBio = cat.contains('biologiques') || cat.contains('imagerie');

                    final Color typeColor = isPresc
                        ? const Color(0xFF007560)
                        : (isBio ? const Color(0xFF007560) : const Color(0xFF007560));

                    final IconData typeIcon = isPresc
                        ? Icons.medication_outlined
                        : (isBio ? Icons.biotech_outlined : Icons.description_outlined);

                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: attached ? const Color(0xFFF4F5F5) : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: attached ? const Color(0xFF007560) : Colors.grey.shade200,
                          width: attached ? 1.5 : 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.02),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: typeColor.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(typeIcon, color: typeColor, size: 20),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item['title'] ?? 'Document',
                                  style: GoogleFonts.outfit(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF1C2B42),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                if (item['doctor_name'] != null && item['doctor_name'].toString().isNotEmpty) ...[
                                  Row(
                                    children: [
                                      Icon(Icons.person_outline, size: 13, color: Colors.grey.shade600),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          'Émis par : ${item['doctor_name']}',
                                          style: GoogleFonts.outfit(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: const Color(0xFF007560),
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                ],
                                Row(
                                  children: [
                                    Icon(Icons.event_note, size: 12, color: Colors.grey.shade500),
                                    const SizedBox(width: 4),
                                    Text(
                                      item['date'] ?? '',
                                      style: GoogleFonts.outfit(
                                        fontSize: 11,
                                        color: Colors.grey.shade700,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                      decoration: BoxDecoration(
                                        color: typeColor.withOpacity(0.08),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        cat.length > 25 ? '${cat.substring(0, 25)}...' : cat,
                                        style: GoogleFonts.outfit(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w600,
                                          color: typeColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          attached
                              ? ElevatedButton3D.icon(
                                  onPressed: () => _toggleDocumentAttachment(item),
                                  icon: const Icon(Icons.check, size: 14),
                                  label: Text('Joint', style: GoogleFonts.outfit(fontSize: 11.5, fontWeight: FontWeight.bold)),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF007560),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    visualDensity: VisualDensity.compact,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                    elevation: 0,
                                  ),
                                )
                              : OutlinedButton3D.icon(
                                  onPressed: () => _toggleDocumentAttachment(item),
                                  icon: const Icon(Icons.add, size: 14),
                                  label: Text('Joindre', style: GoogleFonts.outfit(fontSize: 11.5, fontWeight: FontWeight.bold)),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFF007560),
                                    side: const BorderSide(color: Color(0xFF007560)),
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    visualDensity: VisualDensity.compact,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String key, String label) {
    final selected = _filter == key;
    return InkWell(
      onTap: () => setState(() => _filter = key),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF007560) : const Color(0xFFEDF2F7),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 11.5,
            fontWeight: FontWeight.bold,
            color: selected ? Colors.white : Colors.grey.shade700,
          ),
        ),
      ),
    );
  }

  Widget _buildManualAddTab(double bottomInset) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset + 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Intitulé du document *',
            style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Field3D(child: TextField(
            controller: _titleCtrl,
            decoration: InputDecoration(
              hintText: 'Ex: Radio pulmonaire, Bilan sanguin, Certificat...',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          )),
          const SizedBox(height: 14),
          Text(
            'Catégorie de la pièce *',
            style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: _category,
            isExpanded: true,
            decoration: InputDecoration(
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            items: [
              'Comptes-rendus de consultation et d\'hospitalisation',
              'Résultats d\'examens biologiques et d\'imagerie',
              'Ordonnances et suivis de traitements',
            ]
                .map((c) => DropdownMenuItem(
                      value: c,
                      child: Text(c, style: GoogleFonts.outfit(fontSize: 12), overflow: TextOverflow.ellipsis),
                    ))
                .toList(),
            onChanged: (val) {
              if (val != null) setState(() => _category = val);
            },
          ),
          const SizedBox(height: 14),
          Text(
            'Date du document (classement chronologique) *',
            style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          InkWell(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _docDate,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );
              if (picked != null) {
                setState(() => _docDate = picked);
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade400),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${_docDate.day.toString().padLeft(2, '0')}/${_docDate.month.toString().padLeft(2, '0')}/${_docDate.year}',
                    style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const Icon(Icons.calendar_today, size: 18, color: Color(0xFF007560)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Statut du document *',
            style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: _docStatus,
            decoration: InputDecoration(
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            items: [
              'Confirmé',
              'En attente / Hypothèse',
            ]
                .map((s) => DropdownMenuItem(value: s, child: Text(s, style: GoogleFonts.outfit(fontSize: 12))))
                .toList(),
            onChanged: (val) {
              if (val != null) setState(() => _docStatus = val);
            },
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton3D.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF007560),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                final t = _titleCtrl.text.trim();
                if (t.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Veuillez saisir un intitulé pour la pièce.')),
                  );
                  return;
                }
                final formattedDate =
                    '${_docDate.day.toString().padLeft(2, '0')}/${_docDate.month.toString().padLeft(2, '0')}/${_docDate.year}';
                final isoDate = _docDate.toIso8601String();

                setState(() {
                  widget.attachedDocuments.add({
                    'id': 'manual_${DateTime.now().millisecondsSinceEpoch}',
                    'title': t,
                    'category': _category,
                    'date': formattedDate,
                    'iso_date': isoDate,
                    'status': _docStatus,
                    'doctor_name': 'Document importé par le patient',
                    'source': 'manual_upload',
                    'timestamp': _docDate.millisecondsSinceEpoch,
                  });
                  widget.attachedDocuments.sort((a, b) {
                    final int tA = a['timestamp'] as int? ?? 0;
                    final int tB = b['timestamp'] as int? ?? 0;
                    return tB.compareTo(tA);
                  });
                });
                widget.onDocumentsChanged();
                _titleCtrl.clear();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Document ajouté au dossier avec succès !'),
                    backgroundColor: Color(0xFF007560),
                  ),
                );
              },
              icon: const Icon(Icons.add_circle_outline),
              label: Text('Ajouter cette pièce au dossier', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}