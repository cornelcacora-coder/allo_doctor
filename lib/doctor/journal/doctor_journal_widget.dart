import '/auth/firebase_auth/auth_util.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/components/header_waves_background.dart';
import '/components/document_download_helper.dart';
import '/components/nav_bar_doctor_widget.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/patient/prescription_view_modal.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

class DoctorJournalWidget extends StatefulWidget {
  const DoctorJournalWidget({super.key});

  static String routeName = 'DoctorJournal';
  static String routePath = '/doctorJournal';

  @override
  State<DoctorJournalWidget> createState() => _DoctorJournalWidgetState();
}

class _JournalDocItem {
  final String id;
  final String sourceId;
  final String title;
  final String subtitle;
  final String category;
  final String type; // 'prescription', 'soap', 'patient_doc', 'report'
  final String direction; // 'sent' (envoyé au patient) ou 'received' (reçu du patient)
  final String patientName;
  final String doctorName;
  final DateTime date;
  final String dateStr;
  final String url;
  final Map<String, dynamic> rawData;

  _JournalDocItem({
    required this.id,
    required this.sourceId,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.type,
    required this.direction,
    required this.patientName,
    required this.doctorName,
    required this.date,
    required this.dateStr,
    required this.url,
    required this.rawData,
  });
}

class _DoctorJournalWidgetState extends State<DoctorJournalWidget> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'all'; // 'all', 'prescription', 'soap', 'patient_doc'

  Stream<QuerySnapshot<Map<String, dynamic>>>? _prescriptionsStream;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _soapStream;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _appointmentsStream;
  String? _lastUid;

  void _initStreams() {
    final uid = currentUserUid;
    if (uid.isNotEmpty && uid != _lastUid) {
      _lastUid = uid;
      _prescriptionsStream =
          FirebaseFirestore.instance.collection('prescriptions').where('doctor_uid', isEqualTo: currentUserUid).snapshots();
      _soapStream =
          FirebaseFirestore.instance.collection('soap_notes').where('doctor_uid', isEqualTo: currentUserUid).snapshots();
      _appointmentsStream =
          FirebaseFirestore.instance.collection('appointments').where(Filter.or(Filter('doctor_id', isEqualTo: currentUserUid), Filter('doctor_uid', isEqualTo: currentUserUid))).snapshots();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _fmtDate(DateTime d) {
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  DateTime _parseTimestamp(dynamic ts, [DateTime? fallback]) {
    if (ts is Timestamp) return ts.toDate();
    if (ts is DateTime) return ts;
    return fallback ?? DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    _initStreams();
    final uid = currentUserUid;
    final displayName = currentUserDisplayName;

    return Scaffold(
      backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
          flexibleSpace: const HeaderWavesBackground(),
        automaticallyImplyLeading: true,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Journal des Documents',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Documents envoyés aux patients & reçus',
              style: GoogleFonts.outfit(
                color: Colors.white70,
                fontSize: 12,
              ),
            ),
          ],
        ),
        elevation: 2,
      ),
      body: Stack(
        children: [
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _prescriptionsStream,
            builder: (context, prescSnap) {
              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _soapStream,
                builder: (context, soapSnap) {
                  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _appointmentsStream,
                    builder: (context, apptSnap) {
                      if (prescSnap.connectionState == ConnectionState.waiting &&
                          soapSnap.connectionState == ConnectionState.waiting &&
                          apptSnap.connectionState == ConnectionState.waiting) {
                        return Center(
                          child: CircularProgressIndicator(
                            color: FlutterFlowTheme.of(context).primary,
                          ),
                        );
                      }

                      final List<_JournalDocItem> allDocs = [];

                      // 1. Ordonnances (envoyées par le médecin, reçues par le patient ou traitées par la pharmacie)
                      for (final doc in prescSnap.data?.docs ?? []) {
                        final p = doc.data();
                        final dUid = (p['doctor_uid'] ?? p['doctor_id'] ?? '').toString();
                        final dName = (p['doctor_name'] as String?) ?? '';
                        final pUid = (p['patient_uid'] ?? p['patient_id'] ?? '').toString();
                        final phUid = (p['pharmacy_uid'] ?? p['pharmacy_id'] ?? p['pharmacyId'] ?? '').toString();

                        final cleanDName = dName.toLowerCase().replaceFirst(RegExp(r'^dr\.?\s*'), '').trim();
                        final cleanDisplay = displayName.toLowerCase().replaceFirst(RegExp(r'^dr\.?\s*'), '').trim();

                        final isDoctors = (dUid.isNotEmpty && dUid == uid) ||
                            (cleanDName.isNotEmpty &&
                                cleanDisplay.isNotEmpty &&
                                cleanDName == cleanDisplay);
                        final isReceivedAsPatient = pUid.isNotEmpty && pUid == uid;
                        final isPharmacy = phUid.isNotEmpty && phUid == uid;

                        if (!isDoctors && !isReceivedAsPatient && !isPharmacy && (dUid.isNotEmpty || dName.isNotEmpty)) {
                          continue;
                        }

                        final meds = (p['medications'] as List?) ?? [];
                        final medSummary = meds
                            .take(2)
                            .map((m) => m is Map ? (m['name'] ?? '').toString() : m.toString())
                            .where((s) => s.isNotEmpty)
                            .join(', ');
                        final dt = _parseTimestamp(p['created_at'] ?? p['signature_timestamp']);
                        final patientName = (p['patient_name'] as String?)?.trim().isNotEmpty == true
                            ? p['patient_name'].toString().trim()
                            : 'Patient';
                        final st = (p['status'] as String? ?? '').toLowerCase().trim();
                        final statusText = st == 'delivered' || st == 'livré' || st == 'livrée' || st == 'completed'
                            ? 'Livrée'
                            : (st == 'cancelled' || st == 'canceled' || st == 'annulée' || st == 'annulee'
                                ? 'Annulée'
                                : (st == 'sent_to_pharmacy' || st == 'in_preparation' || st == 'out_for_delivery' || st == 'ready'
                                    ? 'En pharmacie'
                                    : 'Active'));

                        allDocs.add(_JournalDocItem(
                          id: 'presc_${doc.id}',
                          sourceId: doc.id,
                          title: medSummary.isNotEmpty
                              ? 'Ordonnance : $medSummary'
                              : 'Ordonnance médicale',
                          subtitle: '${meds.length} médicament${meds.length > 1 ? 's' : ''} • $statusText',
                          category: 'Ordonnance',
                          type: 'prescription',
                          direction: isDoctors ? 'sent' : 'received',
                          patientName: patientName,
                          doctorName: dName.isNotEmpty ? dName : displayName,
                          date: dt,
                          dateStr: _fmtDate(dt),
                          url: '',
                          rawData: p,
                        ));
                      }

                      // 2. Comptes-rendus SOAP
                      for (final doc in soapSnap.data?.docs ?? []) {
                        final s = doc.data();
                        final dUid = (s['doctor_uid'] as String?) ?? '';
                        final dName = (s['doctor_name'] as String?) ?? '';
                        final pUid = (s['patient_uid'] as String?) ?? '';

                        final isDoctors = (dUid.isNotEmpty && dUid == uid) ||
                            (dName.isNotEmpty &&
                                displayName.isNotEmpty &&
                                dName.toLowerCase() == displayName.toLowerCase());
                        final isReceivedAsPatient = pUid.isNotEmpty && pUid == uid;

                        if (!isDoctors && !isReceivedAsPatient) continue;

                        final dt = _parseTimestamp(s['created_at']);
                        final patientName = (s['patient_name'] as String?)?.trim().isNotEmpty == true
                            ? s['patient_name'].toString().trim()
                            : 'Patient';
                        final analysis = (s['analysis'] ?? s['assessment'] ?? '').toString().trim();

                        allDocs.add(_JournalDocItem(
                          id: 'soap_${doc.id}',
                          sourceId: doc.id,
                          title: analysis.isNotEmpty
                              ? 'Compte-rendu : ${analysis.length > 42 ? '${analysis.substring(0, 42)}...' : analysis}'
                              : 'Compte-rendu de consultation (SOAP)',
                          subtitle: 'Note clinique SOAP',
                          category: 'Compte-rendu',
                          type: 'soap',
                          direction: isDoctors ? 'sent' : 'received',
                          patientName: patientName,
                          doctorName: dName.isNotEmpty ? dName : displayName,
                          date: dt,
                          dateStr: _fmtDate(dt),
                          url: '',
                          rawData: {
                            ...s,
                            'assessment': s['assessment'] ?? s['analysis'] ?? '',
                          },
                        ));
                      }

                      // 3. Documents joints aux rendez-vous & notes médicales
                      for (final doc in apptSnap.data?.docs ?? []) {
                        final a = doc.data();
                        final dId = (a['doctor_id'] as String?) ?? '';
                        final dName = (a['doctor_name'] as String?) ?? '';
                        final pId = (a['patient_id'] as String?) ?? '';

                        final isDoctors = (dId.isNotEmpty && dId == uid) ||
                            (dName.isNotEmpty &&
                                displayName.isNotEmpty &&
                                dName.toLowerCase() == displayName.toLowerCase());
                        final isPatients = pId.isNotEmpty && pId == uid;

                        if (!isDoctors && !isPatients) continue;

                        final dt = _parseTimestamp(a['created_at'] ?? a['dateTime']);
                        final patientName = (a['patient_name'] as String?)?.trim().isNotEmpty == true
                            ? a['patient_name'].toString().trim()
                            : 'Patient';

                        final rawDocs = a['medical_documents'] as List?;
                        if (rawDocs != null) {
                          for (int i = 0; i < rawDocs.length; i++) {
                            final item = rawDocs[i];
                            if (item is Map) {
                              final t = (item['title'] as String?)?.trim().isNotEmpty == true
                                  ? item['title'].toString().trim()
                                  : 'Pièce médicale jointe';
                              final cat = (item['category'] as String?) ?? 'Document Patient';
                              final docDateStr = (item['date'] as String?)?.trim().isNotEmpty == true
                                  ? item['date'].toString().trim()
                                  : _fmtDate(dt);
                              final fileUrl = (item['url'] as String?) ?? (item['file_url'] as String?) ?? '';
                              final itemMap = Map<String, dynamic>.from(item);
                              itemMap['patient_name'] ??= patientName;
                              itemMap['doctor_name'] ??= dName.isNotEmpty ? dName : displayName;

                              allDocs.add(_JournalDocItem(
                                id: 'apptdoc_${doc.id}_$i',
                                sourceId: '${doc.id}_$i',
                                title: t,
                                subtitle: cat,
                                category: 'Document Patient',
                                type: 'patient_doc',
                                direction: isDoctors ? 'received' : 'sent',
                                patientName: patientName,
                                doctorName: dName.isNotEmpty ? dName : displayName,
                                date: dt,
                                dateStr: docDateStr,
                                url: fileUrl,
                                rawData: itemMap,
                              ));
                            }
                          }
                        }

                        final report = (a['doctor_notes'] as String?) ??
                            (a['consultation_report'] as String?) ??
                            (a['conclusion'] as String?) ??
                            '';
                        if (report.trim().isNotEmpty) {
                          allDocs.add(_JournalDocItem(
                            id: 'apptreport_${doc.id}',
                            sourceId: doc.id,
                            title: 'Compte-rendu RDV : ${report.length > 38 ? '${report.substring(0, 38)}...' : report}',
                            subtitle: 'Note du médecin sur consultation',
                            category: 'Compte-rendu',
                            type: 'report',
                            direction: isDoctors ? 'sent' : 'received',
                            patientName: patientName,
                            doctorName: dName.isNotEmpty ? dName : displayName,
                            date: dt,
                            dateStr: _fmtDate(dt),
                            url: '',
                            rawData: {
                              'title': 'Compte-rendu de consultation',
                              'category': 'Compte-rendu médical',
                              'patient_name': patientName,
                              'doctor_name': dName.isNotEmpty ? dName : displayName,
                              'date': _fmtDate(dt),
                              'content': report,
                            },
                          ));
                        }
                      }

                      // Trier par date la plus récente
                      allDocs.sort((a, b) => b.date.compareTo(a.date));

                      final sentCount = allDocs.where((d) => d.direction == 'sent').length;
                      final receivedCount = allDocs.where((d) => d.direction == 'received').length;

                      final filtered = allDocs.where((d) {
                        if (_selectedFilter == 'prescription' && d.type != 'prescription') return false;
                        if (_selectedFilter == 'soap' && d.type != 'soap' && d.type != 'report') return false;
                        if (_selectedFilter == 'patient_doc' && d.type != 'patient_doc') return false;
                        if (_searchQuery.isNotEmpty) {
                          final q = _searchQuery.toLowerCase();
                          return d.title.toLowerCase().contains(q) ||
                              d.patientName.toLowerCase().contains(q) ||
                              d.category.toLowerCase().contains(q) ||
                              d.dateStr.toLowerCase().contains(q);
                        }
                        return true;
                      }).toList();

                      return Column(
                        children: [
                          // Résumé en haut
                          Container(
                            margin: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF0F8A7E), Color(0xFF00C896)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _buildHeaderStat('Total', '${allDocs.length}', Icons.folder_copy_rounded),
                                Container(width: 1, height: 30, color: Colors.white24),
                                _buildHeaderStat('Envoyés', '$sentCount', Icons.outbox_rounded),
                                Container(width: 1, height: 30, color: Colors.white24),
                                _buildHeaderStat('Reçus', '$receivedCount', Icons.move_to_inbox_rounded),
                              ],
                            ),
                          ),

                          // Barre de recherche
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            child: Field3D(child: TextField(
                              controller: _searchController,
                              onChanged: (v) => setState(() => _searchQuery = v.trim()),
                              decoration: InputDecoration(
                                hintText: 'Rechercher un patient, une ordonnance, un document...',
                                hintStyle: GoogleFonts.outfit(fontSize: 13, color: Colors.grey),
                                prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF0F8A7E)),
                                suffixIcon: _searchQuery.isNotEmpty
                                    ? IconButton3D(
                                        icon: const Icon(Icons.clear, size: 18),
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() => _searchQuery = '');
                                        },
                                      )
                                    : null,
                                filled: true,
                                fillColor: Colors.white,
                                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 14),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey.shade200),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey.shade200),
                                ),
                              ),
                            )),
                          ),

                          // Filtres par type
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            child: Row(
                              children: [
                                _buildFilterChip('all', 'Tous (${allDocs.length})'),
                                const SizedBox(width: 8),
                                _buildFilterChip('prescription', 'Ordonnances'),
                                const SizedBox(width: 8),
                                _buildFilterChip('soap', 'Comptes-rendus'),
                                const SizedBox(width: 8),
                                _buildFilterChip('patient_doc', 'Documents Patients'),
                              ],
                            ),
                          ),

                          // Liste des documents
                          Expanded(
                            child: filtered.isEmpty
                                ? Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(32.0),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.folder_open_rounded,
                                              size: 54, color: Colors.grey.shade400),
                                          const SizedBox(height: 12),
                                          Text(
                                            'Aucun document trouvé',
                                            style: GoogleFonts.outfit(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: const Color(0xFF0D2B1F),
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Les ordonnances, comptes-rendus et pièces médicales envoyés ou reçus apparaîtront ici.',
                                            textAlign: TextAlign.center,
                                            style: GoogleFonts.outfit(
                                              fontSize: 13,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                : ListView3D.builder(
                                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 100),
                                    itemCount: filtered.length,
                                    itemBuilder: (context, index) => _buildDocCard(filtered[index]),
                                  ),
                          ),
                        ],
                      );
                    },
                  );
                },
              );
            },
          ),
          const Align(
            alignment: AlignmentDirectional(0.0, 1.0),
            child: NavBarDoctorWidget(),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderStat(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Colors.white70, size: 20),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.outfit(color: Colors.white70, fontSize: 11.5),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFilterChip(String key, String label) {
    final selected = _selectedFilter == key;
    return ChoiceChip(
      label: Text(
        label,
        style: GoogleFonts.outfit(
          fontSize: 12.5,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? Colors.white : const Color(0xFF0D2B1F),
        ),
      ),
      selected: selected,
      selectedColor: const Color(0xFF0F8A7E),
      backgroundColor: Colors.white,
      side: BorderSide(color: selected ? const Color(0xFF0F8A7E) : Colors.grey.shade300),
      onSelected: (_) => setState(() => _selectedFilter = key),
    );
  }

  Widget _buildDocCard(_JournalDocItem item) {
    Color catColor;
    IconData catIcon;
    if (item.type == 'prescription') {
      catColor = const Color(0xFF0F8A7E);
      catIcon = Icons.medication_rounded;
    } else if (item.type == 'soap' || item.type == 'report') {
      catColor = const Color(0xFF0F8A7E);
      catIcon = Icons.description_rounded;
    } else {
      catColor = const Color(0xFF1976D2);
      catIcon = Icons.attach_file_rounded;
    }

    final isSent = item.direction == 'sent';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5ECE8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: catColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(catIcon, color: catColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0D2B1F),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Patient : ${item.patientName} • ${item.dateStr}',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isSent
                      ? const Color(0xFF00A884).withValues(alpha: 0.12)
                      : const Color(0xFF1976D2).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isSent ? 'Envoyé' : 'Reçu',
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isSent ? const Color(0xFF00A884) : const Color(0xFF1976D2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton3D.icon(
                  onPressed: () => _viewDocument(item),
                  icon: const Icon(Icons.visibility_outlined, size: 17),
                  label: Text(
                    'Voir',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0F8A7E),
                    side: const BorderSide(color: Color(0xFF0F8A7E)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton3D.icon(
                  onPressed: () => _downloadDocument(item),
                  icon: const Icon(Icons.download_rounded, size: 17, color: Colors.white),
                  label: Text(
                    'Télécharger',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F8A7E),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _viewDocument(_JournalDocItem item) {
    if (item.type == 'prescription') {
      showModalBottomSheet3D(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => PrescriptionViewModal(
          prescriptionId: item.sourceId,
          prescriptionData: item.rawData,
        ),
      );
      return;
    }

    if (item.type == 'soap') {
      final s = item.rawData;
      showDialog3D(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text3D(child: Text(
            'Compte-rendu SOAP • ${item.patientName}',
            style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
          )),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _soapLine('Subjectif', s['subjective']?.toString() ?? ''),
                _soapLine('Objectif', s['objective']?.toString() ?? ''),
                _soapLine('Analyse', (s['analysis'] ?? s['assessment'] ?? '').toString()),
                _soapLine('Plan', s['plan']?.toString() ?? ''),
              ],
            ),
          ),
          actions: [
            TextButton3D(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Fermer'),
            ),
            ElevatedButton3D.icon(
              onPressed: () {
                Navigator.pop(ctx);
                _downloadDocument(item);
              },
              icon: const Icon(Icons.download_rounded, size: 16, color: Colors.white),
              label: const Text('Télécharger', style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F8A7E)),
            ),
          ],
        ),
      );
      return;
    }

    // Document patient ou compte-rendu RDV
    final content = (item.rawData['content'] ??
            item.rawData['notes'] ??
            item.rawData['description'] ??
            '')
        .toString();
    showDialog3D(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text3D(child: Text(
          item.title,
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
        )),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Patient : ${item.patientName}', style: GoogleFonts.outfit(fontSize: 13)),
            Text('Date : ${item.dateStr}', style: GoogleFonts.outfit(fontSize: 13)),
            Text('Catégorie : ${item.subtitle}', style: GoogleFonts.outfit(fontSize: 13, color: Colors.grey.shade700)),
            if (content.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F9F7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(content, style: GoogleFonts.outfit(fontSize: 13)),
              ),
            ],
            if (item.url.isNotEmpty) ...[
              const SizedBox(height: 10),
              TextButton3D.icon(
                onPressed: () async {
                  final uri = Uri.tryParse(item.url);
                  if (uri != null) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                },
                icon: const Icon(Icons.open_in_new, size: 16),
                label: const Text('Ouvrir la pièce jointe'),
              ),
            ],
          ],
        ),
        actions: [
          TextButton3D(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer'),
          ),
          ElevatedButton3D.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _downloadDocument(item);
            },
            icon: const Icon(Icons.download_rounded, size: 16, color: Colors.white),
            label: const Text('Télécharger', style: TextStyle(color: Colors.white)),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F8A7E)),
          ),
        ],
      ),
    );
  }

  Widget _soapLine(String label, String val) {
    if (val.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              fontSize: 12.5,
              color: const Color(0xFF0F8A7E),
            ),
          ),
          const SizedBox(height: 2),
          Text(val, style: GoogleFonts.outfit(fontSize: 13)),
        ],
      ),
    );
  }

  Future<void> _downloadDocument(_JournalDocItem item) async {
    if (item.type == 'prescription') {
      await DocumentDownloadHelper.downloadPrescription(
        context,
        prescriptionId: item.sourceId,
        data: item.rawData,
      );
    } else if (item.type == 'soap') {
      await DocumentDownloadHelper.downloadSoapNote(
        context,
        noteId: item.sourceId,
        data: item.rawData,
      );
    } else {
      if (item.url.isNotEmpty) {
        final uri = Uri.tryParse(item.url);
        if (uri != null && await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
          return;
        }
      }
      await DocumentDownloadHelper.downloadMedicalDocument(
        context,
        docId: item.sourceId,
        data: item.rawData,
      );
    }
  }
}
