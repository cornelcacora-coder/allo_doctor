import '/flutter_flow/app_material_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'intro_model.dart';
export 'intro_model.dart';

class IntroWidget extends StatefulWidget {
  const IntroWidget({super.key});

  static String routeName = 'Intro';
  static String routePath = '/intro';

  @override
  State<IntroWidget> createState() => _IntroWidgetState();
}

class _Role {
  const _Role(this.icon, this.title, this.subtitle, this.image, this.route, this.height);
  final IconData icon;
  final String title;
  final String subtitle;
  final String image;
  final String route;
  final double height;
}

class _IntroWidgetState extends State<IntroWidget> {
  late IntroModel _model;
  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => IntroModel());
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final patient = _Role(Icons.person_rounded, 'Patient', 'Je cherche des soins',
        'assets/images/real_patient.jpg', LoginPatientWidget.routeName, 250);
    final doctor = _Role(Icons.medical_services_rounded, 'Médecin', 'Je propose des consultations',
        'assets/images/real_doctor.jpg', LoginDoctorWidget.routeName, 200);
    final pharma = _Role(Icons.medication_rounded, 'Pharmacien', 'Je gère une pharmacie',
        'assets/images/real_pharmacist.jpg', LoginPharmacyWidget.routeName, 200);
    final clinic = _Role(Icons.local_hospital_rounded, 'Établissement', 'Hôpital, clinique, labo',
        'assets/images/real_hospital.jpg', LoginClinicWidget.routeName, 250);
    final courier = _Role(Icons.delivery_dining_rounded, 'Livreur', 'Courses santé & livraisons express',
        'assets/images/real_delivery.jpg', LoginLivreurWidget.routeName, 170);

    return Scaffold(
      key: scaffoldKey,
      backgroundColor: AppPalette.bgLight,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 24),
              children: [
                // ─── En-tête ──────────────────────────────────────────
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: [AppPalette.primary, AppPalette.secondary]),
                      ),
                      child: const Icon(Icons.health_and_safety_rounded, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 10),
                    Text('Allô Docteur',
                        style: GoogleFonts.outfit(
                            fontSize: 19, fontWeight: FontWeight.w800, color: AppPalette.primary)),
                  ],
                ),
                const SizedBox(height: 22),
                Text('Bienvenue 👋',
                    style: GoogleFonts.outfit(fontSize: 15, color: AppPalette.textMuted)),
                Text('Choisissez votre espace',
                    style: GoogleFonts.outfit(
                        fontSize: 27, fontWeight: FontWeight.w800, color: AppPalette.textDark, height: 1.2)),
                const SizedBox(height: 18),

                // ─── Grille façon Pinterest ───────────────────────────
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(children: [
                        _PinCard(role: patient),
                        const SizedBox(height: 12),
                        _PinCard(role: pharma),
                      ]),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(children: [
                        _PinCard(role: doctor),
                        const SizedBox(height: 12),
                        _PinCard(role: clinic),
                      ]),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _PinCard(role: courier, wide: true),
                const SizedBox(height: 22),

                Text(
                  'En continuant, vous acceptez nos Conditions d\'utilisation\net notre Politique de confidentialité.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(fontSize: 11.5, color: AppPalette.textMuted, height: 1.4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PinCard extends StatefulWidget {
  const _PinCard({required this.role, this.wide = false});
  final _Role role;
  final bool wide;

  @override
  State<_PinCard> createState() => _PinCardState();
}

class _PinCardState extends State<_PinCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final r = widget.role;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: () => context.pushNamed(r.route),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1,
        duration: const Duration(milliseconds: 140),
        child: Container(
          height: r.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [BoxShadow(color: Color(0x220D2B1F), blurRadius: 16, offset: Offset(0, 6))],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(r.image, fit: BoxFit.cover),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.35, 1],
                    colors: [Colors.transparent, Color(0xE6003D32)],
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: Icon(r.icon, color: AppPalette.primary, size: 21),
                ),
              ),
              Positioned(
                left: 14,
                right: 14,
                bottom: 14,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(r.title,
                              style: GoogleFonts.outfit(
                                  fontSize: widget.wide ? 20 : 18,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white)),
                          const SizedBox(height: 2),
                          Text(r.subtitle,
                              maxLines: 2,
                              style: GoogleFonts.outfit(
                                  fontSize: 12.5, color: Colors.white.withValues(alpha: 0.88), height: 1.25)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(color: Color(0xFF00C896), shape: BoxShape.circle),
                      child: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
