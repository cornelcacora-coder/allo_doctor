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
  const _Role(this.icon, this.title, this.subtitle, this.image, this.route);
  final IconData icon;
  final String title;
  final String subtitle;
  final String image;
  final String route;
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
    final roles = [
      _Role(Icons.person_rounded, 'Je suis un patient', 'Je cherche des soins',
          'assets/images/real_patient.jpg', LoginPatientWidget.routeName),
      _Role(Icons.medical_services_rounded, 'Je suis médecin', 'Je propose des consultations',
          'assets/images/real_doctor.jpg', LoginDoctorWidget.routeName),
      _Role(Icons.medication_rounded, 'Je suis pharmacien', 'Je gère une pharmacie',
          'assets/images/real_pharmacist.jpg', LoginPharmacyWidget.routeName),
      _Role(Icons.local_hospital_rounded, 'Établissement de santé', 'Hôpital, clinique ou laboratoire',
          'assets/images/real_hospital.jpg', LoginClinicWidget.routeName),
      _Role(Icons.delivery_dining_rounded, 'Je suis livreur', 'Courses santé & livraisons express',
          'assets/images/real_delivery.jpg', LoginLivreurWidget.routeName),
    ];

    return Scaffold(
      key: scaffoldKey,
      backgroundColor: AppPalette.bgLight,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              child: Stack(
                children: [
                  // ─── En-tête vert avec le vrai logo ─────────────────
                  Container(
                    height: 290,
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF00513F), AppPalette.primary, AppPalette.secondary],
                      ),
                      borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -40,
                          top: -30,
                          child: Container(
                            width: 180,
                            height: 180,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.06),
                            ),
                          ),
                        ),
                        Positioned(
                          left: -30,
                          bottom: 40,
                          child: Container(
                            width: 110,
                            height: 110,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.05),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 52,
                                    height: 52,
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: const [
                                        BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 4)),
                                      ],
                                    ),
                                    child: Image.asset('assets/images/Logo_Mini-removebg-preview.png'),
                                  ),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Allô Docteur',
                                          style: GoogleFonts.outfit(
                                              fontSize: 21, fontWeight: FontWeight.w800, color: Colors.white)),
                                      Text('Votre santé, à portée de main',
                                          style: GoogleFonts.outfit(
                                              fontSize: 12.5, color: Colors.white.withValues(alpha: 0.85))),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 26),
                              Text('Choisissez votre espace',
                                  style: GoogleFonts.outfit(
                                      fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white, height: 1.2)),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _chip(Icons.videocam_rounded, 'Téléconsultation'),
                                  _chip(Icons.local_pharmacy_rounded, 'Pharmacie'),
                                  _chip(Icons.delivery_dining_rounded, 'Livraison'),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ─── Cartes des profils (chevauchent l'en-tête) ─────
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 250, 18, 24),
                    child: Column(
                      children: [
                        for (var i = 0; i < roles.length; i++) ...[
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 1),
                            duration: Duration(milliseconds: 380 + i * 110),
                            curve: Curves.easeOutCubic,
                            builder: (context, t, child) => Opacity(
                              opacity: t,
                              child: Transform.translate(offset: Offset(0, 24 * (1 - t)), child: child),
                            ),
                            child: _RoleCard(role: roles[i]),
                          ),
                          const SizedBox(height: 12),
                        ],
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.lock_rounded, size: 14, color: AppPalette.primary),
                            const SizedBox(width: 6),
                            Text('Vos données de santé sont protégées',
                                style: GoogleFonts.outfit(
                                    fontSize: 12.5, fontWeight: FontWeight.w600, color: AppPalette.primary)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'En continuant, vous acceptez nos Conditions d\'utilisation\net notre Politique de confidentialité.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(fontSize: 11.5, color: AppPalette.textMuted, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _chip(IconData icon, String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Colors.white),
            const SizedBox(width: 5),
            Text(label,
                style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white)),
          ],
        ),
      );
}

class _RoleCard extends StatefulWidget {
  const _RoleCard({required this.role});
  final _Role role;

  @override
  State<_RoleCard> createState() => _RoleCardState();
}

class _RoleCardState extends State<_RoleCard> {
  bool _pressed = false;
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final r = widget.role;
    final active = _pressed || _hover;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: () => context.pushNamed(r.route),
        child: AnimatedScale(
          scale: _pressed ? 0.98 : 1,
          duration: const Duration(milliseconds: 120),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: active ? AppPalette.secondary : AppPalette.border),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0D2B1F).withValues(alpha: active ? 0.10 : 0.05),
                  blurRadius: active ? 18 : 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 62,
                  height: 62,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ClipOval(
                        child: Image.asset(r.image, width: 62, height: 62, fit: BoxFit.cover),
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: AppPalette.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: Icon(r.icon, color: Colors.white, size: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.title,
                          style: GoogleFonts.outfit(
                              fontSize: 16, fontWeight: FontWeight.w700, color: AppPalette.textDark)),
                      const SizedBox(height: 3),
                      Text(r.subtitle,
                          style: GoogleFonts.outfit(fontSize: 12.5, color: AppPalette.textMuted)),
                    ],
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: active ? AppPalette.primary : AppPalette.soft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.chevron_right_rounded,
                      size: 22, color: active ? Colors.white : AppPalette.primary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
