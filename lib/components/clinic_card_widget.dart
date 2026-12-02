import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/components/universal_chat_sheet.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'clinic_card_model.dart';
export 'clinic_card_model.dart';

class ClinicCardWidget extends StatefulWidget {
  const ClinicCardWidget({
    super.key,
    String? name,
    String? location,
    String? distance,
    this.cover,
    this.bookMeet,
    this.contactClinic,
    this.services,
    this.clinicUserId,
  })  : this.name = name ?? 'City General Hospital',
        this.location = location ?? 'Downtown Medical Plaza',
        this.distance = distance ?? '1.2 km';

  final String name;
  final String location;
  final String distance;
  final String? cover;
  final List<String>? services;
  final String? clinicUserId;

  /// book  an appointement
  final Future Function()? bookMeet;

  final Future Function()? contactClinic;

  @override
  State<ClinicCardWidget> createState() => _ClinicCardWidgetState();
}

class _ClinicCardWidgetState extends State<ClinicCardWidget> {
  late ClinicCardModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => ClinicCardModel());

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.maybeDispose();

    super.dispose();
  }

  // ── Affichage dynamique des services de la clinique ──
  Widget _buildServiceTags(BuildContext context) {
    final allServices = widget.services ?? [];

    if (allServices.isEmpty) {
      // Fallback : tags génériques si aucun service n'est renseigné
      return Wrap(
        spacing: 8.0,
        runSpacing: 8.0,
        children: [
          _serviceChip(context, 'Consultation', isHighlight: false),
        ],
      );
    }

    return Wrap(
      spacing: 8.0,
      runSpacing: 8.0,
      children: allServices.map((service) {
        final label = service.isNotEmpty
            ? service[0].toUpperCase() + service.substring(1)
            : service;
        // Mise en avant des services "Analyse" avec couleur verte
        final isAnalyse = service.toLowerCase().contains('analyse') ||
            service.toLowerCase().contains('laboratoire');
        return _serviceChip(context, label, isHighlight: isAnalyse);
      }).toList(),
    );
  }

  Widget _serviceChip(BuildContext context, String label,
      {bool isHighlight = false}) {
    if (isHighlight) {
      return Container(
        decoration: BoxDecoration(
          color: const Color(0xFFE6F7F1),
          borderRadius: BorderRadius.circular(8.0),
          border: Border.all(
            color: const Color(0xFF00A86B).withValues(alpha: 0.3),
          ),
        ),
        padding: const EdgeInsetsDirectional.fromSTEB(10.0, 3.0, 10.0, 3.0),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            color: const Color(0xFF007A3E),
            fontWeight: FontWeight.w600,
            fontSize: 12.0,
          ),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: FlutterFlowTheme.of(context).accent2,
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(
          color: const Color(0x62397BD2),
        ),
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(10.0, 3.0, 10.0, 3.0),
      child: Text(
        label,
        style: FlutterFlowTheme.of(context).bodyMedium.override(
              font: GoogleFonts.outfit(
                fontWeight:
                    FlutterFlowTheme.of(context).bodyMedium.fontWeight,
                fontStyle:
                    FlutterFlowTheme.of(context).bodyMedium.fontStyle,
              ),
              color: const Color(0xFF165AC5),
              letterSpacing: 0.0,
              fontWeight:
                  FlutterFlowTheme.of(context).bodyMedium.fontWeight,
              fontStyle:
                  FlutterFlowTheme.of(context).bodyMedium.fontStyle,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: FlutterFlowTheme.of(context).secondaryBackground,
        borderRadius: BorderRadius.circular(12.0),
        shape: BoxShape.rectangle,
        border: Border.all(
          color: FlutterFlowTheme.of(context).alternate,
          width: 1.0,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(12.0),
        child: Container(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisSize: MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Builder(
                    builder: (context) {
                      final hasValidCover = widget.cover != null &&
                          widget.cover!.trim().isNotEmpty &&
                          !widget.cover!.contains('ANd9GcS-LQ2') &&
                          (widget.cover!.startsWith('http://') ||
                              widget.cover!.startsWith('https://'));
                      return Container(
                        width: 48.0,
                        height: 48.0,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF4FF),
                          borderRadius: BorderRadius.circular(10.0),
                          border: Border.all(
                            color: const Color(0xFFD6E4FF),
                            width: 1.0,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(9.0),
                          child: hasValidCover
                              ? Image.network(
                                  widget.cover!,
                                  width: double.infinity,
                                  height: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Center(
                                    child: Image.asset(
                                      'assets/images/5987354.png',
                                      width: 28.0,
                                      height: 28.0,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                )
                              : Center(
                                  child: Image.asset(
                                    'assets/images/5987354.png',
                                    width: 28.0,
                                    height: 28.0,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                        ),
                      );
                    },
                  ),
                  Expanded(
                    flex: 1,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          valueOrDefault<String>(
                            widget!.name,
                            'City General Hospital',
                          ),
                          maxLines: 1,
                          style: FlutterFlowTheme.of(context)
                              .titleMedium
                              .override(
                                font: GoogleFonts.outfit(
                                  fontWeight: FontWeight.bold,
                                  fontStyle: FlutterFlowTheme.of(context)
                                      .titleMedium
                                      .fontStyle,
                                ),
                                color: FlutterFlowTheme.of(context).primaryText,
                                letterSpacing: 0.0,
                                fontWeight: FontWeight.bold,
                                fontStyle: FlutterFlowTheme.of(context)
                                    .titleMedium
                                    .fontStyle,
                                lineHeight: 1.4,
                              ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.location_on_rounded,
                              color: Color(0xFF165AC5),
                              size: 14.0,
                            ),
                            Text(
                              valueOrDefault<String>(
                                widget!.location,
                                'Centre Ville ',
                              ),
                              style: FlutterFlowTheme.of(context)
                                  .bodySmall
                                  .override(
                                    font: GoogleFonts.outfit(
                                      fontWeight: FlutterFlowTheme.of(context)
                                          .bodySmall
                                          .fontWeight,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .bodySmall
                                          .fontStyle,
                                    ),
                                    color: Color(0xFF165AC5),
                                    letterSpacing: 0.0,
                                    fontWeight: FlutterFlowTheme.of(context)
                                        .bodySmall
                                        .fontWeight,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .bodySmall
                                        .fontStyle,
                                    lineHeight: 1.4,
                                  ),
                            ),
                          ].divide(SizedBox(width: 4.0)),
                        ),
                      ].divide(SizedBox(height: 4.0)),
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: FlutterFlowTheme.of(context).accent2,
                      borderRadius: BorderRadius.circular(8.0),
                      shape: BoxShape.rectangle,
                    ),
                    child: Padding(
                      padding:
                          EdgeInsetsDirectional.fromSTEB(8.0, 4.0, 8.0, 4.0),
                      child: Container(
                        child: Row(
                          mainAxisSize: MainAxisSize.max,
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              width: 6.0,
                              height: 6.0,
                              decoration: BoxDecoration(
                                color: FlutterFlowTheme.of(context).success,
                                borderRadius: BorderRadius.circular(9999.0),
                                shape: BoxShape.rectangle,
                              ),
                            ),
                            Text(
                              'Ouvert',
                              style: FlutterFlowTheme.of(context)
                                  .labelSmall
                                  .override(
                                    font: GoogleFonts.outfit(
                                      fontWeight: FontWeight.bold,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .labelSmall
                                          .fontStyle,
                                    ),
                                    color: FlutterFlowTheme.of(context)
                                        .secondaryText,
                                    letterSpacing: 0.0,
                                    fontWeight: FontWeight.bold,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .labelSmall
                                        .fontStyle,
                                    lineHeight: 1.3,
                                  ),
                            ),
                          ].divide(SizedBox(width: 4.0)),
                        ),
                      ),
                    ),
                  ),
                ].divide(SizedBox(width: 16.0)),
              ),
              Divider(
                height: 16.0,
                thickness: 1.0,
                indent: 0.0,
                endIndent: 0.0,
                color: FlutterFlowTheme.of(context).alternate,
              ),
              _buildServiceTags(context),
              Align(
                alignment: AlignmentDirectional(-0.08, 0.1),
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(0.0, 10.0, 0.0, 0.0),
                  child: Row(
                    mainAxisSize: MainAxisSize.max,
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      InkWell(
                        splashColor: Colors.transparent,
                        focusColor: Colors.transparent,
                        hoverColor: Colors.transparent,
                        highlightColor: Colors.transparent,
                        onTap: () {
                          if (widget.clinicUserId != null &&
                              widget.clinicUserId!.isNotEmpty) {
                            openChat(
                              context,
                              otherUserId: widget.clinicUserId!,
                              otherUserName: widget.name,
                              otherUserRole: 'clinique',
                            );
                          } else {
                            widget.contactClinic?.call();
                          }
                        },
                        child: Container(
                          width: 150.0,
                          height: 38.0,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE6F7F1),
                            borderRadius: BorderRadius.circular(10.0),
                            border: Border.all(
                              color: const Color(0xFF00A86B).withValues(alpha: 0.5),
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.max,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Contacter',
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF00583A),
                                  fontSize: 13.0,
                                ),
                              ),
                              const SizedBox(width: 8.0),
                              const Icon(
                                Icons.chat_bubble_outline_rounded,
                                color: Color(0xFF00583A),
                                size: 16.0,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12.0),
                      InkWell(
                        splashColor: Colors.transparent,
                        focusColor: Colors.transparent,
                        hoverColor: Colors.transparent,
                        highlightColor: Colors.transparent,
                        onTap: () async {
                          await widget.bookMeet?.call();
                        },
                        child: Container(
                          width: 150.0,
                          height: 38.0,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF00583A), Color(0xFF00A86B)],
                              stops: [0.0, 1.0],
                              begin: AlignmentDirectional(1.0, -1.0),
                              end: AlignmentDirectional(-1.0, 1.0),
                            ),
                            borderRadius: BorderRadius.circular(10.0),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF00A86B).withValues(alpha: 0.25),
                                blurRadius: 8.0,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.max,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Rendez-vous',
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  fontSize: 13.0,
                                ),
                              ),
                              const SizedBox(width: 6.0),
                              const Icon(
                                Icons.calendar_today_rounded,
                                color: Colors.white,
                                size: 14.0,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ].divide(const SizedBox(height: 12.0)),
          ),
        ),
      ),
    );
  }
}
