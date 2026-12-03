import 'package:cloud_firestore/cloud_firestore.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '/backend/clinic_services_util.dart';
import '/components/universal_chat_sheet.dart';
import '/flutter_flow/flutter_flow_theme.dart';

export 'clinic_card_model.dart';

/// Couleur unique de la carte : un seul accent, le reste en tons neutres.
const _accent = Color(0xFF007560);

/// Carte d'une clinique : le patient choisit directement l'un de ses services pour prendre rendez-vous.
class ClinicCardWidget extends StatefulWidget {
  const ClinicCardWidget({
    super.key,
    required this.name,
    required this.location,
    required this.clinicId,
    this.cover,
    this.clinicUserId,
    this.contactClinic,
    this.onSelectService,
    this.serviceFilter,
  });

  /// Mot-clé de catégorie (ex. 'labo') : n'affiche que les services correspondants ; la carte disparaît si aucun.
  final String? serviceFilter;

  final String name;
  final String location;
  final String clinicId;
  final String? cover;
  final String? clinicUserId;
  final Future Function()? contactClinic;
  final void Function(String serviceId, String serviceName)? onSelectService;

  @override
  State<ClinicCardWidget> createState() => _ClinicCardWidgetState();
}

class _ClinicCardWidgetState extends State<ClinicCardWidget> {
  static const _collapsedCount = 4;
  bool _expanded = false;

  void _contact() {
    if ((widget.clinicUserId ?? '').isNotEmpty) {
      openChat(context, otherUserId: widget.clinicUserId!, otherUserName: widget.name, otherUserRole: 'clinique');
    } else {
      widget.contactClinic?.call();
    }
  }

  String get _initials {
    final words = widget.name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '+';
    if (words.length == 1) return words.first.substring(0, 1).toUpperCase();
    return (words[0][0] + words[1][0]).toUpperCase();
  }

  bool _matches(Map<String, dynamic> data) {
    final f = widget.serviceFilter;
    if (f == null || f.isEmpty) return true;
    String norm(Object? v) => (v ?? '').toString().toLowerCase().replaceAll('é', 'e');
    return norm(data['name']).contains(f) || norm(data['type']).contains(f) || norm(data['code']).contains(f);
  }

  @override
  Widget build(BuildContext context) => Card3D(child: Builder(builder: _buildCard3D));

  Widget _buildCard3D(BuildContext context) {
    if (widget.serviceFilter == null) return _card(context);
    return StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
      stream: bookableClinicServices(widget.clinicId),
      builder: (context, snap) {
        if (snap.hasData && !snap.data!.any((d) => _matches(d.data()))) return const SizedBox.shrink();
        return _card(context);
      },
    );
  }

  Widget _card(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.alternate),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 16, 12, 16), child: _header(theme)),
          Divider(height: 1, thickness: 1, color: theme.alternate),
          _services(theme),
        ],
      ),
    );
  }

  Widget _header(FlutterFlowTheme theme) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _accent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            _initials,
            style: GoogleFonts.outfit(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: 0.5),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(fontSize: 16.5, fontWeight: FontWeight.w700, color: theme.primaryText),
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  Icon(Icons.place_outlined, size: 14, color: theme.secondaryText),
                  const SizedBox(width: 3),
                  Flexible(
                    child: Text(
                      widget.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(fontSize: 13, color: theme.secondaryText),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        OutlinedButton3D.icon(
          onPressed: _contact,
          icon: Icon(Icons.chat_bubble_outline_rounded, size: 16, color: theme.primaryText),
          label: Text('Contacter',
              style: GoogleFonts.outfit(fontSize: 12.5, fontWeight: FontWeight.w600, color: theme.primaryText)),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            side: BorderSide(color: theme.alternate),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ],
    );
  }

  Widget _services(FlutterFlowTheme theme) {
    return StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
      stream: bookableClinicServices(widget.clinicId),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))),
          );
        }
        final services = snap.data!.where((d) => _matches(d.data())).toList();
        if (services.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Text('Aucun service disponible pour le moment.',
                style: GoogleFonts.outfit(fontSize: 13, color: theme.secondaryText)),
          );
        }
        final visible = _expanded ? services : services.take(_collapsedCount).toList();
        final hidden = services.length - visible.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              child: Text(
                'Choisissez un service',
                style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600, color: theme.secondaryText),
              ),
            ),
            for (var i = 0; i < visible.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, indent: 16, endIndent: 16, color: theme.alternate),
              _serviceRow(theme, visible[i]),
            ],
            if (services.length > _collapsedCount)
              InkWell(
                onTap: () => setState(() => _expanded = !_expanded),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(border: Border(top: BorderSide(color: theme.alternate))),
                  alignment: Alignment.center,
                  child: Text(
                    _expanded ? 'Voir moins' : 'Voir les $hidden autres services',
                    style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600, color: _accent),
                  ),
                ),
              )
            else
              const SizedBox(height: 6),
          ],
        );
      },
    );
  }

  Widget _serviceRow(FlutterFlowTheme theme, QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final name = (data['name'] ?? 'Service').toString();
    final is24h = data['is_24h'] == true;

    return InkWell(
      onTap: () => widget.onSelectService?.call(doc.id, name),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Icon(_serviceIcon((data['type'] ?? data['code'] ?? name).toString().toLowerCase()),
                size: 20, color: theme.secondaryText),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(fontSize: 14.5, fontWeight: FontWeight.w500, color: theme.primaryText),
              ),
            ),
            if (is24h)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text('24h/24',
                    style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w500, color: theme.secondaryText)),
              ),
            Icon(Icons.chevron_right_rounded, size: 22, color: theme.secondaryText),
          ],
        ),
      ),
    );
  }

  static IconData _serviceIcon(String t) {
    if (t.contains('urgence')) return Icons.emergency_outlined;
    if (t.contains('mater') || t.contains('gyn')) return Icons.pregnant_woman_outlined;
    if (t.contains('pedia') || t.contains('pédia')) return Icons.child_care_outlined;
    if (t.contains('chir') || t.contains('bloc')) return Icons.healing_outlined;
    if (t.contains('labo')) return Icons.biotech_outlined;
    if (t.contains('imag') || t.contains('radio')) return Icons.monitor_heart_outlined;
    if (t.contains('pharma')) return Icons.local_pharmacy_outlined;
    if (t.contains('hospit') || t.contains('rea') || t.contains('réa')) return Icons.bed_outlined;
    return Icons.medical_services_outlined;
  }
}
