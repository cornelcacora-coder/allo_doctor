import '/components/leave_duty_dialog.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/components/header_waves_background.dart';
import '/backend/slot_counter_service.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/establishment_service.dart';
import '/clinique/clinic_d_m_p/clinic_d_m_p_widget.dart';
import '/clinique/clinic_labo/clinic_labo_widget.dart';
import '/components/admission_dialog_helper.dart';
import '/components/clinic_invoices_widgets.dart';
import '/components/episode_attending_panel.dart';

/// Interface dédiée d'un service dans un établissement.
/// S'adapte automatiquement au rôle du soignant :
/// - accueil / caisse : admissions & encaissement (jamais de contenu médical)
/// - aide_soignant / brancardier : missions & consignes (jamais de dossier médical)
/// - infirmier : constantes, allergies, soins à administrer (sans notes complètes)
/// - biologiste / technicien : accès direct au circuit laboratoire
/// - medecin / interne : dossiers du service, avis, transferts, relève
/// - chef_service : vue complète + équipe du service + revue accès d'urgence + réattribution
class ServiceWorkspacePage extends StatefulWidget {
  const ServiceWorkspacePage({
    super.key,
    required this.clinicId,
    required this.clinicName,
    required this.serviceId,
    required this.serviceName,
    required this.role,
  });

  final String clinicId;
  final String clinicName;
  final String serviceId;
  final String serviceName;
  final String role;

  @override
  State<ServiceWorkspacePage> createState() => _ServiceWorkspacePageState();
}

class _ServiceWorkspacePageState extends State<ServiceWorkspacePage> {
  String get _role => widget.role.toLowerCase();
  bool get _isAdminOrCashier =>
      _role == 'accueil' ||
      _role == 'caisse' ||
      _role == 'secretaire' ||
      widget.serviceName.toLowerCase().contains('accueil') ||
      widget.serviceName.toLowerCase().contains('caisse');
  bool get _isAccueilService =>
      widget.serviceName.toLowerCase().contains('accueil') || _role == 'accueil' || _role == 'secretaire';
  bool get _isCaisseService => widget.serviceName.toLowerCase().contains('caisse') || _role == 'caisse';
  bool get _isCashierOnly => _isCaisseService && !_isAccueilService;
  bool get _isSupport => _role == 'aide_soignant' || _role == 'brancardier';
  bool get _isNurse => _role == 'infirmier' || _role == 'infirmiere';
  bool get _isLab => _role == 'biologiste' || _role == 'technicien' || _role == 'preleveur';
  bool get _isChief => _role == 'chef_service';
  bool get _canSeeMedicalDossier => !_isAdminOrCashier && !_isSupport;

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
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.serviceName,
              style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            Text(
              '${widget.clinicName} · ${EstablishmentService.getRoleLabel(widget.role)}',
              style: GoogleFonts.outfit(fontSize: 11.5, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          // Le circuit labo n'a rien à faire à l'accueil ni à la caisse.
          if (!_isAdminOrCashier &&
              (_isLab || _isChief || widget.serviceName.toLowerCase().contains('lab')))
            IconButton3D(
              tooltip: 'Ouvrir circuit Laboratoire',
              icon: const Icon(Icons.biotech_rounded),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ClinicLaboWidget()),
                );
              },
            ),
          // Item 8 : Bouton PIN appareil partagé (tous les rôles sur poste partagé)
          IconButton3D(
            tooltip: 'Définir PIN appareil partagé',
            icon: const Icon(Icons.lock_outline_rounded),
            onPressed: _showSetPinDialog,
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('establishment_memberships')
            .doc('${widget.clinicId}_$uid')
            .snapshots(),
        builder: (context, memSnap) {
          final memData = memSnap.data?.data();
          final isOwner = uid == widget.clinicId;
          final isOnDuty = (memData?['is_on_duty'] as bool?) ?? isOwner;
          final status = (memData?['status'] as String?) ?? 'active';

          if (!isOwner && memSnap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!isOwner && memData?['service_id'] != widget.serviceId) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Accès refusé : vous n\'êtes pas affecté au service ${widget.serviceName}.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(fontSize: 15, color: Colors.red.shade700, fontWeight: FontWeight.w600),
                ),
              ),
            );
          }

          if (status != 'active') {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Votre accès à ce service a été suspendu ou retiré par l\'établissement.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(fontSize: 15, color: Colors.red.shade700, fontWeight: FontWeight.w600),
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Carte statut de garde + rappel des droits du rôle
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isOnDuty ? const Color(0xFF007560) : Colors.grey.shade300,
                    width: isOnDuty ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isOnDuty ? Icons.verified_user_rounded : Icons.bedtime_outlined,
                      color: isOnDuty ? const Color(0xFF007560) : Colors.grey,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isOnDuty ? 'Vous êtes EN GARDE' : 'Hors garde — Prise de poste requise',
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: isOnDuty ? const Color(0xFF007560) : Colors.black87,
                            ),
                          ),
                          Text(
                            _roleScopeDescription(),
                            style: GoogleFonts.outfit(fontSize: 11.5, color: Colors.grey.shade700),
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: isOnDuty,
                      activeColor: const Color(0xFF007560),
                      onChanged: (v) async {
                        try {
                          // Pas de repos tant que des patients n'ont pas été attribués à un collègue.
                          if (!v &&
                              !await ensureDossiersTransferred(context, clinicId: widget.clinicId, userUid: uid)) {
                            return;
                          }
                          await EstablishmentService.setDutyStatus(
                            clinicId: widget.clinicId,
                            userUid: uid,
                            isOnDuty: v,
                          );
                        } on StateError catch (e) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text(e.message),
                            backgroundColor: Colors.red.shade700,
                            duration: const Duration(seconds: 6),
                          ));
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (!isOnDuty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.lock_clock_outlined, size: 40, color: Colors.orange),
                      const SizedBox(height: 8),
                      Text(
                        'Prenez votre garde pour accéder aux patients du service',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Conformément au protocole, l\'accès aux dossiers et alertes n\'est ouvert que pendant votre garde.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                )
              else ...[
                // Bloc spécial Laboratoire
                if (_isLab) ...[
                  ElevatedButton3D.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ClinicLaboWidget()),
                      );
                    },
                    icon: const Icon(Icons.biotech_rounded, color: Colors.white),
                    label: Text('Ouvrir le circuit des examens (Postes & Validation)',
                        style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF007560),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Dernière note de relève reçue pour ce service
                _buildLatestHandoverBanner(),

                // Item 6 : Alertes vitales non lues (médecin / chef / infirmier)
                if (_canSeeMedicalDossier || _isNurse) _buildActiveAlertsSection(),

                // Item 5 : Cosignatures en attente (chef / médecin titulaire)
                if (_isChief || (_role == 'medecin')) _buildCosignatureSection(),

                // Bloc Chef de service : Équipe & Accès d'urgence
                if (_isChief) _buildChiefSection(),

                // Accueil : patients attendus, envoyés vers le service choisi au rendez-vous
                if (_isAccueilService) _buildAccueilAppointmentsSection(),

                // Caisse : uniquement les factures émises par les autres services
                if (_isCaisseService) _buildCashierInvoicesSection(),

                if (!_isCashierOnly) ...[
                  // Transferts & invitations entrants pour ce service
                  _buildIncomingInvitationsSection(),

                  // Liste des patients du service filtrée selon le rôle
                  _buildServicePatientsList(),
                ],
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildCashierInvoicesSection() => CashierInvoicesSection(clinicId: widget.clinicId);

  String _roleScopeDescription() {
    if (_isCashierOnly) return 'Vue caisse : encaissement des factures émises par les services.';
    if (_isAdminOrCashier) return 'Vue administrative & admissions (contenu médical masqué).';
    if (_isSupport) return 'Vue missions, lit et consignes (dossier médical masqué).';
    if (_isNurse) return 'Vue plan de soins, constantes & allergies.';
    if (_isLab) return 'Vue examens demandés & validation biologique.';
    if (_isChief) return 'Vue Chef de service : dossiers, équipe et contrôle des urgences.';
    return 'Vue praticien : dossiers du service, prescriptions et invitations.';
  }

  Widget _buildLatestHandoverBanner() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('shift_handovers')
          .where('clinic_id', isEqualTo: widget.clinicId)
          .where('service_id', isEqualTo: widget.serviceId)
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
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.amber.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.amber.shade300),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '📋 Relève reçue de $fromName :',
                style: GoogleFonts.outfit(fontSize: 12.5, fontWeight: FontWeight.bold, color: Colors.amber.shade900),
              ),
              if (note.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(note, style: GoogleFonts.outfit(fontSize: 13, color: Colors.black87)),
                ),
              if (alerts.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('⚠ Points critiques : $alerts',
                      style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.red.shade700)),
                ),
            ],
          ),
        );
      },
    );
  }

  // Écoute créée une seule fois pour la liste de l'accueil.
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _accueilStream = FirebaseFirestore.instance
      .collection('appointments')
      .where(Filter.or(
        Filter('clinic_id', isEqualTo: widget.clinicId),
        Filter('clinic_uid', isEqualTo: widget.clinicId),
      ))
      .snapshots();

  /// Accueil : voit seulement qui arrive et pour quel service, puis l'y envoie.
  Widget _buildAccueilAppointmentsSection() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _accueilStream,
      builder: (context, snap) {
        const closed = ['transferred', 'cancelled', 'rejected', 'completed', 'refused'];
        final docs = (snap.data?.docs ?? [])
            .where((d) => !closed.contains((d.data()['status'] as String?) ?? ''))
            .toList();

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFE8F5F0),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFB9DDD2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.event_available_rounded, color: const Color(0xFF007560), size: 18),
                  const SizedBox(width: 6),
                  Text(
                    'Patients attendus (${docs.length})',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFF007560)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'À l\'arrivée du patient, envoyez-le vers le service choisi lors de son rendez-vous.',
                style: GoogleFonts.outfit(fontSize: 11.5, color: const Color(0xFF007560)),
              ),
              const SizedBox(height: 8),
              if (docs.isEmpty)
                Text('Aucun rendez-vous en attente.',
                    style: GoogleFonts.outfit(fontSize: 12.5, color: Colors.grey.shade700)),
              ..._expectedGroups(docs),
            ],
          ),
        );
      },
    );
  }

  /// Date et heure prévues de l'arrivée du patient (null si aucune date lisible).
  DateTime? _arrivalTime(Map<String, dynamic> d) {
    final day = (d['day'] ?? '').toString();
    var date = SlotCounterService.dateIn(day);
    if (date == null) {
      final iso = RegExp(r'(\d{4})-(\d{2})-(\d{2})').firstMatch(day);
      if (iso != null) date = DateTime(int.parse(iso[1]!), int.parse(iso[2]!), int.parse(iso[3]!));
    }
    final stored = d['appointment_date'];
    if (date == null && stored is Timestamp) date = stored.toDate();
    if (date == null) return null;
    // Première heure du créneau : « 12:00 », « 8h - 10h », « 10h00 - 10h30 ».
    final time = RegExp(r'(\d{1,2})\s*[h:]\s*(\d{2})?').firstMatch((d['time_slot'] ?? '').toString());
    return DateTime(date.year, date.month, date.day,
        int.tryParse(time?[1] ?? '') ?? 0, int.tryParse(time?[2] ?? '') ?? 0);
  }

  /// Patients attendus : aujourd'hui, puis à venir (par heure d'arrivée), puis les dates dépassées.
  List<Widget> _expectedGroups(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final todayDocs = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    final nextDocs = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    final lateDocs = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    for (final doc in docs) {
      final at = _arrivalTime(doc.data());
      if (at != null && at.isBefore(today)) {
        lateDocs.add(doc);
      } else if (at != null && at.isBefore(tomorrow)) {
        todayDocs.add(doc);
      } else {
        nextDocs.add(doc);
      }
    }
    int byTime(QueryDocumentSnapshot<Map<String, dynamic>> a, QueryDocumentSnapshot<Map<String, dynamic>> b) =>
        (_arrivalTime(a.data()) ?? DateTime(2100)).compareTo(_arrivalTime(b.data()) ?? DateTime(2100));
    todayDocs.sort(byTime);
    nextDocs.sort(byTime);
    lateDocs.sort((a, b) => byTime(b, a)); // les plus récentes d'abord

    Widget title(String label, int count, Color color) => Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 8),
          child: Text('$label ($count)',
              style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 12.5, color: color)),
        );

    return [
      if (todayDocs.isNotEmpty) title('Aujourd\'hui', todayDocs.length, const Color(0xFF007560)),
      ...todayDocs.map(_expectedCard),
      if (nextDocs.isNotEmpty) title('À venir', nextDocs.length, const Color(0xFF007560)),
      ...nextDocs.map(_expectedCard),
      if (lateDocs.isNotEmpty) title('Date dépassée', lateDocs.length, Colors.orange.shade800),
      ...lateDocs.map(_expectedCard),
    ];
  }

  Widget _expectedCard(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final pName = (d['patient_name'] as String?) ?? (d['patientName'] as String?) ?? 'Patient';
    final serviceId = (d['service_id'] as String?) ?? '';
    final serviceName = (d['service_name'] as String?) ?? '';
    final at = _arrivalTime(d);
    String two(int n) => n.toString().padLeft(2, '0');
    final slot = (d['time_slot'] ?? '').toString();
    final when = at == null
        ? [d['day'], d['time_slot']].whereType<String>().where((s) => s.isNotEmpty).join(' · ')
        : '${two(at.day)}/${two(at.month)}/${at.year}${slot.isEmpty ? '' : ' · $slot'}';
    final created = d['created_at'];
    final isNew = created is Timestamp && DateTime.now().difference(created.toDate()).inHours < 24;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE8F5F0)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isNew ? '$pName  •  Nouveau' : pName,
                    style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87)),
                Text(
                  serviceName.isNotEmpty ? '→ $serviceName' : 'Service non précisé',
                  style: GoogleFonts.outfit(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: serviceName.isNotEmpty ? const Color(0xFF007560) : Colors.orange.shade800,
                  ),
                ),
                if (when.isNotEmpty)
                  Text(when, style: GoogleFonts.outfit(fontSize: 11.5, color: Colors.grey.shade700)),
              ],
            ),
          ),
          ElevatedButton3D.icon(
            onPressed: () => serviceId.isNotEmpty
                ? _sendArrivedPatient(doc, pName, serviceId, serviceName)
                : _pickServiceForArrival(doc, pName),
            icon: const Icon(Icons.how_to_reg_rounded, size: 15, color: Colors.white),
            label: Text(
              serviceId.isNotEmpty ? 'Arrivé : envoyer' : 'Choisir le service',
              style: GoogleFonts.outfit(fontSize: 11.5, color: Colors.white, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF007560),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendArrivedPatient(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
    String pName,
    String serviceId,
    String serviceName,
  ) async {
    final d = doc.data();
    final pUid = (d['patient_uid'] as String?) ?? (d['patient_id'] as String?) ?? (d['patientId'] as String?) ?? '';
    final motif = [d['appointment_cause'], d['symptoms'], d['motif'], d['reason']]
        .whereType<String>()
        .firstWhere((s) => s.trim().isNotEmpty, orElse: () => 'Rendez-vous');
    try {
      final episodeId = await EstablishmentService.openCareEpisode(
        clinicId: widget.clinicId,
        clinicName: widget.clinicName,
        serviceId: serviceId,
        serviceName: serviceName,
        patientUid: pUid,
        patientName: pName,
        actorUid: currentUserUid,
        actorName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Accueil',
        motif: motif,
        accessMode: serviceName.toLowerCase().contains('urgence') ? 'urgence' : 'code',
        requirePatientConsent: false,
      );
      await doc.reference.update({
        'status': 'transferred',
        'arrived_at': FieldValue.serverTimestamp(),
        'care_episode_id': episodeId,
      });
      if (!mounted) return;
      // Patient inscrit (hors urgence) : le service ne l'ouvre qu'après son accord.
      final needsConsent = pUid.isNotEmpty && !serviceName.toLowerCase().contains('urgence');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(needsConsent
            ? '$pName envoyé vers $serviceName. En attente de son accord : « Autoriser » sur son application, ou son code à saisir ici (« Valider par code »).'
            : '$pName envoyé vers $serviceName ✓'),
        duration: Duration(seconds: needsConsent ? 10 : 4),
        backgroundColor: const Color(0xFF007560),
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Envoi impossible : $e'),
        backgroundColor: Colors.red.shade700,
      ));
    }
  }

  /// Anciens rendez-vous sans service : l'accueil choisit le service destinataire.
  Future<void> _pickServiceForArrival(QueryDocumentSnapshot<Map<String, dynamic>> doc, String pName) async {
    final svcSnap = await FirebaseFirestore.instance
        .collection('clinics')
        .doc(widget.clinicId)
        .collection('services')
        .orderBy('name')
        .get();
    final services = svcSnap.docs
        .where((s) => s.id != widget.serviceId)
        .map((s) => {'id': s.id, 'name': (s.data()['name'] as String?) ?? 'Service'})
        .toList();
    if (services.isEmpty || !mounted) return;
    final picked = await showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('Envoyer $pName vers…', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15)),
        children: services
            .map((s) => SimpleDialogOption(
                  onPressed: () => Navigator.pop(ctx, s),
                  child: Text(s['name']!, style: GoogleFonts.outfit(fontSize: 14)),
                ))
            .toList(),
      ),
    );
    if (picked == null) return;
    await _sendArrivedPatient(doc, pName, picked['id']!, picked['name']!);
  }

  Widget _buildIncomingInvitationsSection() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('service_invitations')
          .where('target_clinic_id', isEqualTo: widget.clinicId)
          .where('to_service_id', isEqualTo: widget.serviceId)
          .where('status', isEqualTo: 'pending')
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) return const SizedBox.shrink();

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFE8F5F0),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFB9DDD2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.move_to_inbox_rounded, color: const Color(0xFF007560), size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Transferts & invitations entrants (${docs.length})',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: const Color(0xFF007560),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...docs.map((doc) {
                final d = doc.data();
                final invType = ((d['type'] as String?) ?? 'avis').toUpperCase();
                final pName = (d['patient_name'] as String?) ?? 'Patient';
                final fromSvc = (d['from_service_name'] as String?) ?? 'Service';
                final fromClinic = (d['clinic_name'] as String?) ?? '';
                final isExternal = d['is_external'] == true ||
                    ((d['target_clinic_id'] as String?) ?? '') != ((d['clinic_id'] as String?) ?? '');
                final consentStatus = (d['patient_consent_status'] as String?) ?? 'not_required';
                final needsConsent = isExternal && consentStatus != 'granted';

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE8F5F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$invType · $pName',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isExternal && fromClinic.isNotEmpty
                            ? 'De : $fromClinic ($fromSvc)'
                            : 'De : $fromSvc',
                        style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade700),
                      ),
                      if (needsConsent)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '⏳ En attente de l\'accord du patient',
                            style: GoogleFonts.outfit(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.orange.shade800,
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton3D.icon(
                              onPressed: () async {
                                      try {
                                        await EstablishmentService.respondServiceInvitation(
                                          invitationId: doc.id,
                                          responderUid: currentUserUid,
                                          responderName: currentUserDisplayName.isNotEmpty
                                              ? currentUserDisplayName
                                              : widget.serviceName,
                                          accept: true,
                                        );
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text('$pName accepté dans ${widget.serviceName}.'),
                                              backgroundColor: const Color(0xFF00A884),
                                            ),
                                          );
                                        }
                                      } catch (e) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red),
                                          );
                                        }
                                      }
                                    },
                              icon: const Icon(Icons.check_rounded, size: 15, color: Colors.white),
                              label: Text('Accepter', style: GoogleFonts.outfit(fontSize: 12, color: Colors.white)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF007560),
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton3D.icon(
                              onPressed: () async {
                                try {
                                  await EstablishmentService.respondServiceInvitation(
                                    invitationId: doc.id,
                                    responderUid: currentUserUid,
                                    responderName: currentUserDisplayName.isNotEmpty
                                        ? currentUserDisplayName
                                        : widget.serviceName,
                                    accept: false,
                                    rejectionReason: 'Refusé par le service',
                                  );
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red),
                                    );
                                  }
                                }
                              },
                              icon: const Icon(Icons.close_rounded, size: 15, color: Colors.red),
                              label: Text('Refuser', style: GoogleFonts.outfit(fontSize: 12, color: Colors.red)),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Colors.red),
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
    );
  }

  Widget _buildChiefSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('ÉQUIPE DU SERVICE & CONTRÔLE',
            style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF007560))),
        const SizedBox(height: 8),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('establishment_memberships')
              .where('clinic_id', isEqualTo: widget.clinicId)
              .where('service_id', isEqualTo: widget.serviceId)
              .where('status', isEqualTo: 'active')
              .snapshots(),
          builder: (context, snap) {
            final members = snap.data?.docs ?? [];
            return Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFDCEEE6)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Membres affectés (${members.length})',
                      style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 6),
                  ...members.map((m) {
                    final d = m.data();
                    final onDuty = (d['is_on_duty'] as bool?) ?? false;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Icon(Icons.circle, size: 9, color: onDuty ? const Color(0xFF00A884) : Colors.grey),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              EstablishmentService.getRoleLabel((d['role'] as String?) ?? 'medecin'),
                              style: GoogleFonts.outfit(fontSize: 12.5),
                            ),
                          ),
                          Text(onDuty ? 'En garde' : 'Repos',
                              style: GoogleFonts.outfit(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: onDuty ? const Color(0xFF007560) : Colors.grey)),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            );
          },
        ),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('service_invitations')
              .where('clinic_id', isEqualTo: widget.clinicId)
              .where('status', isEqualTo: 'pending')
              .snapshots(),
          builder: (context, invSnap) {
            final now = DateTime.now();
            final expired = (invSnap.data?.docs ?? []).where((doc) {
              final exp = (doc.data()['expires_at'] as Timestamp?)?.toDate();
              return exp != null && now.isAfter(exp);
            }).toList();

            if (expired.isEmpty) return const SizedBox.shrink();

            return Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E0),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.timer_off_outlined, color: Colors.deepOrange, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Invitations expirées à réattribuer (${expired.length})',
                          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.deepOrange),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...expired.map((doc) {
                    final d = doc.data();
                    final toSvc = (d['to_service_name'] as String?) ?? 'Service';
                    final invType = ((d['type'] as String?) ?? 'avis').toUpperCase();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '$invType → $toSvc (sans réponse)',
                              style: GoogleFonts.outfit(fontSize: 12.5, fontWeight: FontWeight.w500),
                            ),
                          ),
                          ElevatedButton3D(
                            onPressed: () => _showReassignDialog(doc.id, toSvc),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepOrange,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              elevation: 0,
                            ),
                            child: Text('Réattribuer', style: GoogleFonts.outfit(fontSize: 11.5, fontWeight: FontWeight.bold)),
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
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('audit_reports')
              .where('clinic_id', isEqualTo: widget.clinicId)
              .where('status', isEqualTo: 'pending')
              .snapshots(),
          builder: (context, repSnap) {
            final pendingReports = repSnap.data?.docs ?? [];
            if (pendingReports.isEmpty) return const SizedBox.shrink();

            return Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.flag_rounded, size: 17, color: Colors.red.shade700),
                      const SizedBox(width: 6),
                      Text(
                        'Signalements d\'accès patients (${pendingReports.length})',
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: Colors.red.shade900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...pendingReports.map((doc) {
                    final d = doc.data();
                    final svc = (d['service_name'] as String?) ?? 'Service';
                    final actor = (d['actor_name'] as String?) ?? 'Soignant';
                    final reason = (d['reason'] as String?) ?? '';
                    final patientUid = (d['patient_uid'] as String?) ?? '';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$svc · $actor',
                                  style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  reason,
                                  style: GoogleFonts.outfit(fontSize: 11.5, color: Colors.black87),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton3D(
                            onPressed: () => _showRespondReportDialog(
                              reportId: doc.id,
                              patientUid: patientUid,
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF007560),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              elevation: 0,
                            ),
                            child: Text('Répondre', style: GoogleFonts.outfit(fontSize: 11.5, fontWeight: FontWeight.bold)),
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
      ],
    );
  }

  // ─── Item 6 : Alertes vitales non traitées ──────────────────────────────────

  Widget _buildActiveAlertsSection() {
    EstablishmentService.checkAndEscalateAlerts(
      clinicId: widget.clinicId,
      serviceId: widget.serviceId,
    );

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('alert_escalations')
          .where('clinic_id', isEqualTo: widget.clinicId)
          .where('service_id', isEqualTo: widget.serviceId)
          .where('read_at', isNull: true)
          .snapshots(),
      builder: (context, snap) {
        final alerts = snap.data?.docs ?? [];
        if (alerts.isEmpty) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.red.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.red.shade400, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 20),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '🚨 ALERTES VITALES NON TRAITÉES (${alerts.length})',
                      style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.red.shade900),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...alerts.map((doc) {
                final d = doc.data();
                final created = (d['created_at'] as Timestamp?)?.toDate();
                final age = created != null ? DateTime.now().difference(created).inMinutes : 0;
                final escalated = d['escalated_to_chief'] == true;
                final escalatedAstreinte = d['escalated_to_astreinte'] == true;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${d['patient_name'] ?? 'Patient'} — ${d['alert_type'] ?? ''}',
                              style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 12.5),
                            ),
                            Text((d['description'] as String?) ?? '',
                                style: GoogleFonts.outfit(fontSize: 12, color: Colors.black87)),
                            Text(
                              'Il y a $age min${escalatedAstreinte ? ' · 🔴 Escaladé Astreinte' : (escalated ? ' · ⬆ Escaladé Chef' : '')}',
                              style: GoogleFonts.outfit(
                                  fontSize: 11, color: escalatedAstreinte ? Colors.red : Colors.orange.shade800),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton3D(
                        onPressed: () async {
                          await EstablishmentService.acknowledgeAlert(doc.id, currentUserUid);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Alerte prise en charge ✓'), backgroundColor: Color(0xFF007560)),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red.shade700,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                        ),
                        child: Text('Traiter', style: GoogleFonts.outfit(fontSize: 11.5, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  // ─── Item 5 : Cosignatures en attente ────────────────────────────────────────

  /// L'interne rédige un acte ; il part en cosignature chez le médecin titulaire du dossier.
  Future<void> _submitInternActDialog(
      String episodeId, Map<String, dynamic> ep, String patientUid, String patientName) async {
    final contentCtrl = TextEditingController();
    String actType = 'prescription';
    const types = {
      'prescription': 'Prescription',
      'consultation_note': 'Note de consultation',
      'procedure': 'Acte / geste',
    };
    final ok = await showDialog3D<bool>(
      context: context,
      builder: (dCtx) => StatefulBuilder(
        builder: (dCtx, setD) => AlertDialog(
          title: Text3D(child: Text('Acte à cosigner — $patientName', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16))),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 6,
                children: types.entries
                    .map((e) => ChoiceChip(
                          label: Text(e.value, style: GoogleFonts.outfit(fontSize: 12)),
                          selected: actType == e.key,
                          onSelected: (_) => setD(() => actType = e.key),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 10),
              Field3D(child: TextField(
                controller: contentCtrl,
                maxLines: 5,
                decoration: const InputDecoration(hintText: 'Contenu de l\'acte…', border: OutlineInputBorder()),
              )),
              const SizedBox(height: 6),
              Text(
                (ep['attending_name'] ?? '').toString().isNotEmpty
                    ? 'Sera envoyé au Dr ${ep['attending_name']} (titulaire du dossier).'
                    : 'Aucun titulaire : l\'acte sera visible par les médecins et le chef de service.',
                style: GoogleFonts.outfit(fontSize: 11.5, color: Colors.grey.shade700),
              ),
            ],
          ),
          actions: [
            TextButton3D(onPressed: () => Navigator.pop(dCtx, false), child: const Text('Annuler')),
            ElevatedButton3D(onPressed: () => Navigator.pop(dCtx, true), child: const Text('Soumettre')),
          ],
        ),
      ),
    );
    final content = contentCtrl.text.trim();
    Future.delayed(const Duration(seconds: 1), contentCtrl.dispose); // après la fermeture
    if (ok != true || content.isEmpty) return;
    try {
      await EstablishmentService.submitInternAct(
        clinicId: widget.clinicId,
        serviceId: widget.serviceId,
        serviceName: widget.serviceName,
        episodeId: episodeId,
        patientUid: patientUid,
        patientName: patientName,
        internUid: currentUserUid,
        internName: currentUserDisplayName,
        responsibleDoctorUid: (ep['attending_uid'] ?? '').toString(),
        actType: actType,
        content: content,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Acte envoyé en cosignature ✓'), backgroundColor: Color(0xFF0F8A7E)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red));
    }
  }

  Widget _buildCosignatureSection() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('intern_acts')
          .where('clinic_id', isEqualTo: widget.clinicId)
          .where('service_id', isEqualTo: widget.serviceId)
          .where('cosignature_status', isEqualTo: 'pending')
          .snapshots(),
      builder: (context, snap) {
        final acts = snap.data?.docs ?? [];
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFE8F5F0),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFB9DDD2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.draw_rounded, color: const Color(0xFF007560), size: 18),
                  const SizedBox(width: 6),
                  Text(
                    '✍ Cosignatures en attente (${acts.length})',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFF007560)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (acts.isEmpty)
                Text(
                  'Aucun acte d\'interne en attente de cosignature.',
                  style: GoogleFonts.outfit(fontSize: 12, color: const Color(0xFF007560)),
                ),
              ...acts.map((doc) {
                final d = doc.data();
                final intern = (d['intern_name'] as String?) ?? 'Interne';
                final patient = (d['patient_name'] as String?) ?? 'Patient';
                final actType = (d['act_type'] as String?) ?? 'Acte';
                final content = (d['content'] as String?) ?? '';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$intern → $patient ($actType)',
                          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 12.5)),
                      if (content.isNotEmpty)
                        Text(content.length > 80 ? '${content.substring(0, 80)}…' : content,
                            style: GoogleFonts.outfit(fontSize: 12, color: Colors.black87)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          ElevatedButton3D(
                            onPressed: () => _showCosignDialog(doc.id, patient, actType, content, true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF007560),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              elevation: 0,
                            ),
                            child: Text('Cosigner', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton3D(
                            onPressed: () => _showCosignDialog(doc.id, patient, actType, content, false),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red.shade700,
                              side: BorderSide(color: Colors.red.shade300),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            child: Text('Refuser', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold)),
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
    );
  }

  Future<void> _showCosignDialog(
      String actId, String patient, String actType, String content, bool accept) async {
    final rejectCtrl = TextEditingController();
    await showDialog3D(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text3D(child: Text(
          accept ? '✍ Cosigner l\'acte — $patient' : '❌ Refuser l\'acte — $patient',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15),
        )),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Type : $actType', style: GoogleFonts.outfit(fontSize: 12.5, color: Colors.grey.shade700)),
            if (content.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
                child: Text(content, style: GoogleFonts.outfit(fontSize: 12.5)),
              ),
            ],
            if (!accept) ...[
              const SizedBox(height: 12),
              Field3D(child: TextField(
                controller: rejectCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Motif du refus',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              )),
            ],
          ],
        ),
        actions: [
          TextButton3D(onPressed: () => Navigator.pop(ctx), child: Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey))),
          ElevatedButton3D(
            style: ElevatedButton.styleFrom(backgroundColor: accept ? const Color(0xFF007560) : Colors.red.shade700),
            onPressed: () async {
              await EstablishmentService.cosignInternAct(
                actId: actId,
                chiefUid: currentUserUid,
                chiefName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Chef de service',
                accept: accept,
                rejectReason: !accept ? rejectCtrl.text.trim() : null,
              );
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(accept ? 'Acte cosigné ✓' : 'Acte refusé — Interne notifié'),
                  backgroundColor: accept ? const Color(0xFF007560) : Colors.red.shade700,
                ));
              }
            },
            child: Text(accept ? 'Cosigner' : 'Confirmer refus',
                style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    Future.delayed(const Duration(seconds: 1), rejectCtrl.dispose); // après la fermeture
  }

  // ─── Item 4 : Urgences — Carte santé d'urgence ───────────────────────────────

  Future<void> _showEmergencyCardDialog(String patientUid, String patientName) async {
    final card = await EstablishmentService.getEmergencyCard(patientUid);
    if (!mounted) return;
    await showDialog3D(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.emergency_rounded, color: Colors.red, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Carte urgence — $patientName',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15)),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _emergencyRow(Icons.bloodtype_rounded, 'Groupe sanguin', card['blood_group'] ?? ''),
            _emergencyRow(Icons.warning_rounded, 'Allergies', card['allergies'] ?? ''),
            _emergencyRow(Icons.medication_rounded, 'Traitements en cours', card['current_treatments'] ?? ''),
            _emergencyRow(Icons.phone_rounded, 'Contact d\'urgence',
                '${card['emergency_contact'] ?? ''}${(card['emergency_contact_phone'] ?? '').isNotEmpty ? ' — ${card['emergency_contact_phone']}' : ''}'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.shade300)),
              child: Text(
                '⚠ Données d\'urgence uniquement — Accès complet nécessite le code patient.',
                style: GoogleFonts.outfit(fontSize: 10.5, color: Colors.amber.shade900),
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton3D(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF007560)),
            onPressed: () => Navigator.pop(ctx),
            child: Text('Fermer', style: GoogleFonts.outfit(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _emergencyRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: const Color(0xFF007560)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: GoogleFonts.outfit(fontSize: 11, color: Colors.grey.shade600, fontWeight: FontWeight.w600)),
                Text(value.isNotEmpty ? value : 'Non renseigné',
                    style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Item 8 : Code PIN appareil partagé ──────────────────────────────────────

  Future<void> _showSetPinDialog() async {
    final pinCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? errMsg;
    await showDialog3D(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Text3D(child: Text('🔒 PIN appareil partagé', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15))),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Code PIN à 4 chiffres pour sécuriser votre session.',
                  style: GoogleFonts.outfit(fontSize: 12.5, color: Colors.grey.shade700)),
              const SizedBox(height: 12),
              if (errMsg != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(errMsg!, style: GoogleFonts.outfit(color: Colors.red.shade700, fontSize: 12)),
                ),
              Field3D(child: TextField(
                controller: pinCtrl,
                keyboardType: TextInputType.number,
                maxLength: 4,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Nouveau PIN',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  counterText: '',
                ),
              )),
              const SizedBox(height: 8),
              Field3D(child: TextField(
                controller: confirmCtrl,
                keyboardType: TextInputType.number,
                maxLength: 4,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Confirmer le PIN',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  counterText: '',
                ),
              )),
            ],
          ),
          actions: [
            TextButton3D(onPressed: () => Navigator.pop(ctx), child: Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey))),
            ElevatedButton3D(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF007560)),
              onPressed: () async {
                final pin = pinCtrl.text.trim();
                if (pin.length != 4 || int.tryParse(pin) == null) {
                  setDlg(() => errMsg = 'PIN doit être 4 chiffres.');
                  return;
                }
                if (pin != confirmCtrl.text.trim()) {
                  setDlg(() => errMsg = 'Les codes ne correspondent pas.');
                  return;
                }
                try {
                  await EstablishmentService.setSharedDevicePin(
                    clinicId: widget.clinicId,
                    userUid: currentUserUid,
                    pin: pin,
                  );
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('PIN défini avec succès ✓'),
                      backgroundColor: Color(0xFF007560),
                    ));
                  }
                } catch (e) {
                  setDlg(() => errMsg = 'Erreur : $e');
                }
              },
              child: Text('Enregistrer', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
    Future.delayed(const Duration(seconds: 1), pinCtrl.dispose); // après la fermeture
    Future.delayed(const Duration(seconds: 1), confirmCtrl.dispose); // après la fermeture
  }

  Future<void> _showRespondReportDialog({
    required String reportId,
    required String patientUid,
  }) async {
    final ctrl = TextEditingController();
    final ok = await showDialog3D<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text3D(child: Text('Répondre au signalement', style: GoogleFonts.outfit(fontWeight: FontWeight.bold))),
        content: Field3D(child: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Explication du motif de l\'accès pour le patient...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        )),
        actions: [
          TextButton3D(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey)),
          ),
          ElevatedButton3D(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF007560)),
            onPressed: () async {
              final text = ctrl.text.trim();
              if (text.isEmpty) return;
              await EstablishmentService.respondAuditReport(
                reportId: reportId,
                patientUid: patientUid,
                clinicName: widget.clinicName,
                chiefUid: currentUserUid,
                chiefName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Chef de service',
                responseNote: text,
              );
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            child: Text('Envoyer', style: GoogleFonts.outfit(color: Colors.white)),
          ),
        ],
      ),
    );
    Future.delayed(const Duration(seconds: 1), ctrl.dispose); // après la fermeture
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Réponse envoyée au patient ✓'), backgroundColor: Color(0xFF007560)),
      );
    }
  }

  Future<void> _showReassignDialog(String invitationId, String currentServiceName) async {
    final svcSnap = await FirebaseFirestore.instance
        .collection('clinics')
        .doc(widget.clinicId)
        .collection('services')
        .orderBy('name')
        .get();
    final services = svcSnap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
    if (services.isEmpty || !mounted) return;

    String selectedId = services.first['id'] as String;
    String selectedName = (services.first['name'] as String?) ?? '';

    await showDialog3D(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Text3D(child: Text('Réattribuer l\'invitation', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16))),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Service précédent sans réponse : $currentServiceName',
                  style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade700)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedId,
                decoration: InputDecoration(
                  labelText: 'Nouveau service destinataire',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
                items: services.map((s) => DropdownMenuItem<String>(
                  value: s['id'] as String,
                  child: Text((s['name'] as String?) ?? '', style: GoogleFonts.outfit(fontSize: 13.5)),
                )).toList(),
                onChanged: (v) {
                  if (v != null) {
                    final svc = services.firstWhere((s) => s['id'] == v);
                    setDlg(() {
                      selectedId = v;
                      selectedName = (svc['name'] as String?) ?? '';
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
                await EstablishmentService.reassignServiceInvitation(
                  invitationId: invitationId,
                  toServiceId: selectedId,
                  toServiceName: selectedName,
                  actorUid: currentUserUid,
                  actorName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Chef de service',
                );
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text('Invitation réattribuée à $selectedName ✓'),
                    backgroundColor: const Color(0xFF007560),
                  ));
                }
              },
              child: Text('Réattribuer', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServicePatientsList() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('care_episodes')
          .where(Filter.and(
            Filter('clinic_id', isEqualTo: widget.clinicId),
            _isAdminOrCashier
                ? Filter.or(
                    Filter('current_service_id', isEqualTo: widget.serviceId),
                    Filter('consulting_service_ids', arrayContains: widget.serviceId),
                    Filter('status', isEqualTo: 'pending_consent'),
                  )
                : Filter.or(
                    Filter('current_service_id', isEqualTo: widget.serviceId),
                    Filter('consulting_service_ids', arrayContains: widget.serviceId),
                  ),
          ))
          .snapshots(),
      builder: (context, snap) {
        final all = snap.data?.docs ?? [];
        final episodes = all.where((e) {
          final d = e.data();
          final st = (d['status'] as String?) ?? '';
          final isRelevantStatus = st == 'active' || (_isAdminOrCashier && st == 'pending_consent');
          if (!isRelevantStatus) return false;
          final isPrimary = (d['current_service_id'] as String?) == widget.serviceId;
          final consulting = (d['consulting_service_ids'] as List?) ?? [];
          return isPrimary || consulting.contains(widget.serviceId) || (_isAdminOrCashier && st == 'pending_consent');
        }).toList();

        // Envoyés vers ce service mais pas encore autorisés par le patient : nom seul.
        final waiting = _isAdminOrCashier
            ? const <QueryDocumentSnapshot<Map<String, dynamic>>>[]
            : all
                .where((e) =>
                    e.data()['status'] == 'pending_consent' &&
                    e.data()['current_service_id'] == widget.serviceId)
                .toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (waiting.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('⏳ En attente de l\'accord du patient (${waiting.length})',
                        style: GoogleFonts.outfit(
                            fontSize: 13, fontWeight: FontWeight.bold, color: Colors.amber.shade900)),
                    const SizedBox(height: 4),
                    Text(
                      'Le patient doit appuyer sur « Autoriser » dans son application, ou donner son code à l\'accueil.',
                      style: GoogleFonts.outfit(fontSize: 11.5, color: Colors.black87),
                    ),
                    ...waiting.map((e) => Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text((e.data()['patient_name'] ?? 'Patient').toString(),
                              style: GoogleFonts.outfit(
                                  fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
                        )),
                  ],
                ),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'PATIENTS DU SERVICE (${episodes.length})',
                  style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF007560)),
                ),
                ElevatedButton3D.icon(
                  onPressed: _showAdmitDialog,
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 14, color: Colors.white),
                  label: Text('Admettre', style: GoogleFonts.outfit(fontSize: 11.5, fontWeight: FontWeight.bold, color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.serviceName.toLowerCase().contains('urgence') ? const Color(0xFFDC2626) : const Color(0xFF007560),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (episodes.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Text(
                  'Aucun patient actuellement pris en charge dans ${widget.serviceName}.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(fontSize: 13, color: Colors.grey.shade600),
                ),
              )
            else
              ...episodes.map((epDoc) {
                final ep = epDoc.data();
                final pName = (ep['patient_name'] as String?) ?? 'Patient';
                final pUid = (ep['patient_uid'] as String?) ?? '';
                final motif = (ep['motif'] as String?) ?? '';
                final handover = (ep['handover_notes'] as String?) ?? '';
                final bed = (ep['bed'] as String?) ?? '';
                final status = (ep['status'] as String?) ?? 'active';
                final isPendingConsent = status == 'pending_consent';
                final alerts = (ep['alerts'] as List?) ?? [];
                final vitals = (ep['vitals'] as List?) ?? [];
                final lastVital = vitals.isNotEmpty && vitals.last is Map ? vitals.last as Map : null;
                // Item 4 : tri par couleur
                final triageColor = (ep['triage_color'] as String?) ?? '';
                final isUrgence = (ep['access_mode'] as String?) == 'urgence';
                Color triageBadgeColor = Colors.transparent;
                if (triageColor == 'rouge') triageBadgeColor = Colors.red;
                else if (triageColor == 'orange') triageBadgeColor = Colors.orange;
                else if (triageColor == 'jaune') triageBadgeColor = Colors.amber;
                else if (triageColor == 'vert') triageBadgeColor = const Color(0xFF00A884);

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isPendingConsent ? const Color(0xFFFFF8E1) : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: triageColor.isNotEmpty
                          ? triageBadgeColor
                          : (isPendingConsent ? Colors.amber.shade300 : const Color(0xFFDCEEE6)),
                      width: triageColor.isNotEmpty ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          // Item 4 : badge triage couleur
                          if (triageColor.isNotEmpty) ...[
                            Container(
                              width: 10,
                              height: 10,
                              margin: const EdgeInsets.only(right: 6),
                              decoration: BoxDecoration(color: triageBadgeColor, shape: BoxShape.circle),
                            ),
                          ],
                          Expanded(child: Text(pName, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15))),
                          if (bed.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE0F2F1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text('🛏 $bed', style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF007560))),
                            ),
                        ],
                      ),
                      if (!_isAdminOrCashier && !_isSupport && motif.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text('Motif : $motif', style: GoogleFonts.outfit(fontSize: 12.5, color: Colors.grey.shade700)),
                        ),
                      if (_isAdminOrCashier)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            isPendingConsent ? '⏳ En attente d\'accord patient (ou code)' : 'Statut : Prise en charge ouverte',
                            style: GoogleFonts.outfit(fontSize: 12, color: isPendingConsent ? Colors.amber.shade900 : const Color(0xFF007560)),
                          ),
                        ),
                      if (_isSupport)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            handover.isNotEmpty ? 'Consigne : $handover' : 'Consigne : Surveillance & confort en service ${widget.serviceName}',
                            style: GoogleFonts.outfit(fontSize: 12, color: Colors.black87),
                          ),
                        ),
                      if (!_isAdminOrCashier) CareReferentLines(episode: ep),
                      if (_isNurse && alerts.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text('⚠ Alerte / Allergie : ${alerts.last}',
                              style: GoogleFonts.outfit(fontSize: 12, color: Colors.red.shade700, fontWeight: FontWeight.w600)),
                        ),
                      if (_canSeeMedicalDossier && lastVital != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3FAF8),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Constantes : TA ${lastVital['tension'] ?? '-'} · T° ${lastVital['temperature'] ?? '-'} · Pouls ${lastVital['pouls'] ?? '-'}${(lastVital['spo2'] ?? '').toString().isNotEmpty ? ' · SpO₂ ${lastVital['spo2']}' : ''}',
                              style: GoogleFonts.outfit(fontSize: 11.5, color: const Color(0xFF007560), fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      if (_canSeeMedicalDossier && !_isNurse && !isPendingConsent)
                        EpisodeAttendingPanel(
                          episodeId: epDoc.id,
                          episode: ep,
                          clinicId: widget.clinicId,
                          serviceId: widget.serviceId,
                          role: widget.role,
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
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          // Item 5 : l'interne rédige un acte soumis à la cosignature du titulaire.
                          if (_role == 'interne' && !isPendingConsent)
                            OutlinedButton3D.icon(
                              onPressed: () => _submitInternActDialog(epDoc.id, ep, pUid, pName),
                              icon: const Icon(Icons.draw_outlined, size: 16),
                              label: Text('Acte à cosigner', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600)),
                              style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF007560)),
                            ),
                          // Item 4 : Carte d'urgence (accès sans code en mode urgence)
                          if (isUrgence && pUid.isNotEmpty)
                            OutlinedButton3D.icon(
                              onPressed: () => _showEmergencyCardDialog(pUid, pName),
                              icon: const Icon(Icons.emergency_rounded, size: 15, color: Colors.red),
                              label: Text('Carte urgence', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.red)),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Colors.red),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          if (_isAdminOrCashier && isPendingConsent)
                            ElevatedButton3D.icon(
                              onPressed: () => _showVerifyCodeDialog(epDoc.id, pName),
                              icon: const Icon(Icons.pin_outlined, size: 16, color: Colors.white),
                              label: Text('Valider par code', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFD97706),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          if (_isNurse || (_canSeeMedicalDossier && !isPendingConsent))
                            if (_isNurse)
                              ElevatedButton3D.icon(
                                onPressed: () => _showVitalsDialog(epDoc.id, pName),
                                icon: const Icon(Icons.monitor_heart_outlined, size: 16, color: Colors.white),
                                label: Text('Saisir constantes', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF007560),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                          if (_isSupport || _isNurse)
                            OutlinedButton3D.icon(
                              onPressed: () => _showAssignBedDialog(epDoc.id, pName, bed),
                              icon: const Icon(Icons.bed_outlined, size: 16),
                              label: Text(bed.isEmpty ? 'Assigner lit' : 'Changer lit', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 12)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF007560),
                                side: const BorderSide(color: Color(0xFF007560)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          if (_canSeeMedicalDossier && !isPendingConsent &&
                              EpisodeAttendingPanel.canWorkOn(ep, widget.serviceId, widget.role)) ...[
                            OutlinedButton3D.icon(
                              onPressed: () => _showInviteServiceDialog(ep, epDoc.id),
                              icon: const Icon(Icons.send_rounded, size: 15, color: Color(0xFF007560)),
                              label: Text('Transférer / Inviter', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF007560))),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Color(0xFF007560)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                            if ((ep['current_service_id'] as String?) == widget.serviceId)
                              OutlinedButton3D.icon(
                                onPressed: () => showIssueInvoiceDialog(
                                  context,
                                  clinicId: widget.clinicId,
                                  clinicName: widget.clinicName,
                                  serviceId: widget.serviceId,
                                  serviceName: widget.serviceName,
                                  episodeId: epDoc.id,
                                  patientUid: pUid,
                                  patientName: pName,
                                ),
                                icon: const Icon(Icons.receipt_long_rounded, size: 15, color: Color(0xFFB45309)),
                                label: Text('Facturer', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFFB45309))),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: Color(0xFFB45309)),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                            ...[
                            OutlinedButton3D.icon(
                              onPressed: () => _showAssignBedDialog(epDoc.id, pName, bed),
                              icon: const Icon(Icons.bed_rounded, size: 15, color: Color(0xFF007560)),
                              label: Text('Affecter lit', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF007560))),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Color(0xFF007560)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                            OutlinedButton3D.icon(
                              onPressed: () => _handleDischarge(ep, epDoc.id),
                              icon: const Icon(Icons.exit_to_app_rounded, size: 15, color: Colors.grey),
                              label: Text('Sortie', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade800)),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: Colors.grey.shade400),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                            ],
                          ],
                        ],
                      ),
                    ],
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  Future<void> _showVerifyCodeDialog(String episodeId, String patientName) async {
    final codeCtrl = TextEditingController();
    String? errorMsg;
    await showDialog3D(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Text3D(child: Text('Code patient — $patientName', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16))),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (errorMsg != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(errorMsg!, style: GoogleFonts.outfit(color: Colors.red.shade700, fontSize: 12)),
                ),
              Field3D(child: TextField(
                controller: codeCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Code à 6 chiffres',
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
                final ok = await EstablishmentService.verifyCareEpisodeCode(
                  episodeId: episodeId,
                  code: codeCtrl.text,
                  actorUid: currentUserUid,
                  actorName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Accueil',
                );
                if (!ok) {
                  setDlg(() => errorMsg = 'Code invalide. Vérifiez auprès du patient.');
                  return;
                }
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Accès validé par code patient ✓'),
                    backgroundColor: Color(0xFF00A884),
                  ));
                }
              },
              child: Text('Valider', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showVitalsDialog(String episodeId, String patientName) async {
    final taCtrl = TextEditingController();
    final tempCtrl = TextEditingController();
    final poulsCtrl = TextEditingController();
    final spo2Ctrl = TextEditingController();
    await showDialog3D(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text3D(child: Text('Constantes — $patientName', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16))),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Field3D(child: TextField(controller: taCtrl, decoration: InputDecoration(labelText: 'Tension (ex: 12/8)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))))),
              const SizedBox(height: 8),
              Field3D(child: TextField(controller: tempCtrl, decoration: InputDecoration(labelText: 'Température (ex: 37.2°C)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))))),
              const SizedBox(height: 8),
              Field3D(child: TextField(controller: poulsCtrl, decoration: InputDecoration(labelText: 'Pouls (ex: 78 bpm)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))))),
              const SizedBox(height: 8),
              Field3D(child: TextField(controller: spo2Ctrl, decoration: InputDecoration(labelText: 'SpO₂ (optionnel)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))))),
            ],
          ),
        ),
        actions: [
          TextButton3D(onPressed: () => Navigator.pop(ctx), child: Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey))),
          ElevatedButton3D(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF007560)),
            onPressed: () async {
              await EstablishmentService.addEpisodeVitals(
                episodeId: episodeId,
                actorUid: currentUserUid,
                actorName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Infirmier(ère)',
                tension: taCtrl.text,
                temperature: tempCtrl.text,
                pouls: poulsCtrl.text,
                spo2: spo2Ctrl.text,
              );
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Constantes enregistrées ✓'),
                  backgroundColor: Color(0xFF007560),
                ));
              }
            },
            child: Text('Enregistrer', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _showAssignBedDialog(String episodeId, String patientName, String currentBed) async {
    final bedsSnap = await FirebaseFirestore.instance
        .collection('clinics')
        .doc(widget.clinicId)
        .collection('beds')
        .where('status', isEqualTo: 'libre')
        .get();
    final freeBeds = bedsSnap.docs;
    String? selectedBedId = freeBeds.isNotEmpty ? freeBeds.first.id : null;

    if (!mounted) return;
    await showDialog3D(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Text3D(child: Text('Lit / Chambre — $patientName', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16))),
          content: freeBeds.isEmpty
              ? Text(
                  'Aucun lit libre disponible dans cet établissement.',
                  style: GoogleFonts.outfit(fontSize: 13.5, color: Colors.grey.shade700),
                )
              : DropdownButtonFormField<String>(
                  value: selectedBedId,
                  decoration: InputDecoration(
                    labelText: 'Choisir un lit disponible',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  items: freeBeds.map((b) {
                    final d = b.data();
                    final label = (d['label'] ?? d['room'] ?? d['name'] ?? b.id).toString();
                    return DropdownMenuItem<String>(value: b.id, child: Text(label));
                  }).toList(),
                  onChanged: (v) => setDlg(() => selectedBedId = v),
                ),
          actions: [
            TextButton3D(onPressed: () => Navigator.pop(ctx), child: Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey))),
            if (freeBeds.isNotEmpty)
              ElevatedButton3D(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF007560)),
                onPressed: () async {
                  if (selectedBedId == null) return;
                  final bedDoc = freeBeds.firstWhere((b) => b.id == selectedBedId);
                  final d = bedDoc.data();
                  final bedLabel = (d['label'] ?? d['room'] ?? d['name'] ?? bedDoc.id).toString();
                  await bedDoc.reference.update({
                    'status': 'occupe',
                    'patient_name': patientName,
                    'episode_id': episodeId,
                  });
                  await EstablishmentService.assignEpisodeBed(
                    episodeId: episodeId,
                    bed: bedLabel,
                    actorUid: currentUserUid,
                    actorName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Soignant',
                  );
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text('$patientName affecté à : $bedLabel ✓'),
                      backgroundColor: const Color(0xFF007560),
                    ));
                  }
                },
                child: Text('Affecter', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAdmitDialog() async {
    await AdmissionDialogHelper.show(
      context: context,
      clinicId: widget.clinicId,
      clinicName: widget.clinicName,
      defaultServiceId: widget.serviceId,
      defaultServiceName: widget.serviceName,
      isUrgenceDefault: widget.serviceName.toLowerCase().contains('urgence'),
    );
  }

  // ─── INVITATION & TRANSFERT DEPUIS L'ESPACE DU SERVICE ────────────────────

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
        .doc(widget.clinicId)
        .collection('services')
        .orderBy('name')
        .get();

    final otherServices = servicesSnap.docs
        .where((d) => d.id != widget.serviceId)
        .map((d) => {'id': d.id, 'name': (d.data()['name'] as String?) ?? 'Service'})
        .toList();

    final clinicsSnap = await FirebaseFirestore.instance.collection('clinics').limit(40).get();
    final List<Map<String, dynamic>> externalClinics = [];
    for (final c in clinicsSnap.docs) {
      if (c.id == widget.clinicId) continue;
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

    // Compléter avec les cliniques enregistrées dans `users` (role == 'clinique')
    try {
      final seenIds = externalClinics.map((e) => e['id'] as String).toSet();
      final uClinicsSnap = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'clinique')
          .limit(40)
          .get();
      for (final u in uClinicsSnap.docs) {
        if (u.id == widget.clinicId || seenIds.contains(u.id)) continue;
        final uData = u.data();
        final uName = (uData['display_name'] ?? uData['displayName'] ?? uData['name'] ?? 'Clinique').toString().trim();
        externalClinics.add({
          'id': u.id,
          'name': uName.isNotEmpty ? uName : 'Clinique',
          'free_beds': 0,
        });
      }
    } catch (_) {}

    if (!mounted) return;
    if (otherServices.isEmpty && externalClinics.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucun autre service ou établissement disponible.')),
      );
      return;
    }

    bool isExternal = otherServices.isEmpty;
    String targetId = otherServices.isNotEmpty ? otherServices.first['id']! : 'urgences';
    String targetName = otherServices.isNotEmpty ? otherServices.first['name']! : 'Urgences';
    String targetClinicId = externalClinics.isNotEmpty ? externalClinics.first['id'] as String : widget.clinicId;
    String targetClinicName = externalClinics.isNotEmpty ? externalClinics.first['name'] as String : widget.clinicName;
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
          title: Text3D(child: Text('Transférer / Inviter un service', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16.5))),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (otherServices.isNotEmpty && externalClinics.isNotEmpty) ...[
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('Interne')),
                      ButtonSegment(value: true, label: Text('Autre hôpital/clinique')),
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
                      labelText: 'Établissement destinataire (lits)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    items: externalClinics
                        .map((c) => DropdownMenuItem<String>(
                              value: c['id'] as String,
                              child: Text(
                                '${c['name']} (${c['free_beds']} lits libres)',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ))
                        .toList(),
                    onChanged: (v) async {
                      if (v == null) return;
                      final found = externalClinics.firstWhere((c) => c['id'] == v);
                      final sSnap = await FirebaseFirestore.instance
                          .collection('clinics')
                          .doc(v)
                          .collection('services')
                          .orderBy('name')
                          .get();
                      setDialogState(() {
                        targetClinicId = v;
                        targetClinicName = found['name'] as String;
                        if (sSnap.docs.isNotEmpty) {
                          externalServices = sSnap.docs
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
                      '🔒 Envoi externe : l\'accord préalable du patient sera requis.',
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
                    DropdownMenuItem(value: 'dans_l_heure', child: Text('Dans l\'heure (1h)')),
                    DropdownMenuItem(value: 'aujourdhui', child: Text('Aujourd\'hui (12h)')),
                    DropdownMenuItem(value: 'programmee', child: Text('Programmée (48h)')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedUrgency = v);
                  },
                ),
                const SizedBox(height: 10),
                Field3D(child: TextField(
                  controller: ageCtrl,
                  decoration: InputDecoration(
                    labelText: 'Âge du patient (optionnel)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                )),
                const SizedBox(height: 10),
                Field3D(child: TextField(
                  controller: msgCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Motif / Question clinique *',
                    hintText: 'Précisez votre demande...',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                )),
                const SizedBox(height: 12),
                Text('ÉLÉMENTS PARTAGÉS :',
                    style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFF007560))),
                ...availableScopes.map((scope) => CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: const Color(0xFF007560),
                      title: Text(scope, style: GoogleFonts.outfit(fontSize: 12)),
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
                if (msgCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Veuillez renseigner le motif de la demande.')),
                  );
                  return;
                }
                await EstablishmentService.sendServiceInvitation(
                  episodeId: episodeId,
                  clinicId: widget.clinicId,
                  clinicName: widget.clinicName,
                  patientUid: (episode['patient_uid'] as String?) ?? '',
                  patientName: (episode['patient_name'] as String?) ?? 'Patient',
                  fromServiceId: widget.serviceId,
                  fromServiceName: widget.serviceName,
                  toServiceId: targetId,
                  toServiceName: targetName,
                  type: selectedType,
                  message: msgCtrl.text,
                  senderUid: currentUserUid,
                  senderName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Soignant',
                  urgency: selectedUrgency,
                  sharedScopes: selectedScopes.toList(),
                  patientAge: ageCtrl.text.trim(),
                  targetClinicId: isExternal ? targetClinicId : widget.clinicId,
                  targetClinicName: isExternal ? targetClinicName : widget.clinicName,
                  isExternal: isExternal,
                );
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text('Demande ($selectedType) transmise à $targetName ✓'),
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

  Future<void> _handleDischarge(Map<String, dynamic> ep, String episodeId) async {
    final actorName = currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Soignant';
    final bool crRequired = ep['counter_reference_required'] == true && ep['counter_reference_sent'] != true;

    if (crRequired) {
      await _showCloseWithCounterRefDialog(
        episodeId: episodeId,
        fromClinicName: (ep['referred_from_clinic_name'] as String?) ?? 'l\'établissement d\'origine',
        actorName: actorName,
      );
    } else {
      final confirm = await showDialog3D<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Text3D(child: Text('Confirmer la sortie', style: GoogleFonts.outfit(fontWeight: FontWeight.bold))),
          content: Text('Voulez-vous clôturer la prise en charge de ${(ep['patient_name'] as String?) ?? 'ce patient'} ?'),
          actions: [
            TextButton3D(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
            ElevatedButton3D(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF007560)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirmer Sortie', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );

      if (confirm == true) {
        await EstablishmentService.closeCareEpisode(
          episodeId: episodeId,
          actorUid: currentUserUid,
          actorName: actorName,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Sortie enregistrée — lit libéré ✓'), backgroundColor: Color(0xFF007560)),
          );
        }
      }
    }
  }

  Future<void> _showCloseWithCounterRefDialog({
    required String episodeId,
    required String fromClinicName,
    required String actorName,
  }) async {
    final ctrl = TextEditingController();
    await showDialog3D(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text3D(child: Text('Contre-référence médicale de sortie', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16))),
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
                hintText: 'Diagnostic retenu, traitement réalisé, suites à donner...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            )),
          ],
        ),
        actions: [
          TextButton3D(
            onPressed: () async {
              await EstablishmentService.closeCareEpisode(
                episodeId: episodeId,
                actorUid: currentUserUid,
                actorName: actorName,
              );
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sortie validée (Contre-référence à rédiger plus tard).'), backgroundColor: Colors.orange),
                );
              }
            },
            child: Text('Sortie seule', style: GoogleFonts.outfit(color: Colors.grey.shade700)),
          ),
          ElevatedButton3D(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF007560)),
            onPressed: () async {
              final note = ctrl.text.trim();
              if (note.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Veuillez saisir les conclusions de la contre-référence.')),
                );
                return;
              }
              await EstablishmentService.closeCareEpisode(
                episodeId: episodeId,
                actorUid: currentUserUid,
                actorName: actorName,
                counterReferenceNote: note,
              );
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sortie effectuée & Contre-référence transmise ✓'), backgroundColor: Color(0xFF007560)),
                );
              }
            },
            child: Text('Envoyer contre-référence', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
