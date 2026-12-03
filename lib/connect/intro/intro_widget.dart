import 'dart:math' as math;
import '/flutter_flow/anim3d.dart';

import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'intro_model.dart';
export 'intro_model.dart';

// Couleurs du logo Allô Docteur
const _kDeep = Color(0xFF0F8A7E);
const _kGreen = Color(0xFF139687);
const _kLogo = Color(0xFF1FA463);
const _kMint = Color(0xFF10E891);
const _kInk = Color(0xFF0D2B1F);
const _kMuted = Color(0xFF56605B);

class IntroWidget extends StatefulWidget {
  const IntroWidget({super.key});

  static String routeName = 'Intro';
  static String routePath = '/intro';

  @override
  State<IntroWidget> createState() => _IntroWidgetState();
}

class _Role {
  const _Role(this.icon, this.title, this.subtitle, this.image, this.route, this.tint, this.accent);
  final IconData icon;
  final String title;
  final String subtitle;
  final String image;
  final String route;
  final Color tint;
  final Color accent;
}

class _IntroWidgetState extends State<IntroWidget> with TickerProviderStateMixin {
  late IntroModel _model;
  final scaffoldKey = GlobalKey<ScaffoldState>();
  late final AnimationController _float =
      AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => IntroModel());
  }

  @override
  void dispose() {
    _float.dispose();
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final roles = [
      _Role(Icons.person_rounded, 'Patient', 'Je cherche des soins', 'assets/images/real_patient.jpg',
          LoginPatientWidget.routeName, const Color(0xFFE9F8EF), _kLogo),
      _Role(Icons.medical_services_rounded, 'Médecin', 'Je propose des consultations',
          'assets/images/real_doctor.jpg', LoginDoctorWidget.routeName, const Color(0xFFE6F6F3), _kDeep),
      _Role(Icons.medication_rounded, 'Pharmacien', 'Je gère une pharmacie', 'assets/images/real_pharmacist.jpg',
          LoginPharmacyWidget.routeName, const Color(0xFFE6F6F3), _kDeep),
      _Role(Icons.local_hospital_rounded, 'Établissement', 'Hôpital, clinique, labo',
          'assets/images/real_hospital.jpg', LoginClinicWidget.routeName, const Color(0xFFE9F8EF), _kLogo),
      _Role(Icons.delivery_dining_rounded, 'Livreur', 'Courses santé & livraisons express',
          'assets/images/real_delivery.jpg', LoginLivreurWidget.routeName, const Color(0xFFEFFAF4), _kGreen),
    ];

    return Scaffold(
      key: scaffoldKey,
      backgroundColor: const Color(0xFFF2FAFA),
      body: Column(
        children: [
          // ─── Barre du haut, identique à l'accueil ─────────────────
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [_kDeep, _kGreen]),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    Image.asset('assets/images/Logo_Mini-removebg-preview.png', width: 46, height: 46),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RichText(
                          text: TextSpan(children: [
                            TextSpan(
                                text: 'Allô ',
                                style: GoogleFonts.outfit(
                                    color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900)),
                            TextSpan(
                                text: 'Docteur',
                                style: GoogleFonts.outfit(
                                    color: _kMint, fontSize: 21, fontWeight: FontWeight.w900)),
                          ]),
                        ),
                        Text('Votre santé, notre priorité',
                            style: GoogleFonts.outfit(color: const Color(0xCCFFFFFF), fontSize: 11)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ─── Héros avec vagues ───────────────────────
                      SizedBox(
                        height: 190,
                        child: Stack(
                          children: [
                            Positioned.fill(child: CustomPaint(painter: _WavesPainter())),
                            // Badge ECG flottant en 3D
                            Positioned(
                              right: 22,
                              top: 18,
                              child: AnimatedBuilder(
                                animation: _float,
                                builder: (context, child) {
                                  final t = _float.value * 2 * math.pi;
                                  return Transform(
                                    alignment: Alignment.center,
                                    transform: Matrix4.identity()
                                      ..setEntry(3, 2, 0.002)
                                      ..translateByDouble(0, math.sin(t) * 6, 0, 1)
                                      ..rotateY(math.sin(t) * 0.45)
                                      ..rotateX(math.cos(t) * 0.18),
                                    child: child,
                                  );
                                },
                                child: Container(
                                  width: 64,
                                  height: 64,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      colors: [_kGreen, _kDeep],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    boxShadow: [
                                      BoxShadow(color: Color(0x550F8A7E), blurRadius: 18, offset: Offset(0, 8)),
                                    ],
                                  ),
                                  child: Center(
                                    child: SizedBox(
                                      width: 32,
                                      height: 20,
                                      child: CustomPaint(painter: _PulsePainter()),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(18, 22, 100, 0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: const BoxDecoration(color: _kLogo, shape: BoxShape.circle),
                                    ),
                                    const SizedBox(width: 6),
                                    Text('Bienvenue sur Allô Docteur',
                                        style: GoogleFonts.outfit(
                                            fontSize: 13, fontWeight: FontWeight.w600, color: _kDeep)),
                                  ]),
                                  const SizedBox(height: 8),
                                  Text3D(child: Text('Qui êtes-vous ?',
                                      style: GoogleFonts.outfit(
                                          fontSize: 28, fontWeight: FontWeight.w900, color: _kInk, height: 1.15))),
                                  const SizedBox(height: 8),
                                  Text('Choisissez votre espace,',
                                      style: GoogleFonts.outfit(fontSize: 13.5, color: _kMuted)),
                                  Text('on s\'occupe du reste !',
                                      style: GoogleFonts.outfit(fontSize: 13.5, color: _kMuted)),
                                  SizedBox(
                                    width: 70,
                                    height: 8,
                                    child: CustomPaint(painter: _SmilePainter()),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // ─── Cartes des profils ──────────────────────
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: LayoutBuilder(builder: (context, c) {
                          final w = (c.maxWidth - 12) / 2;
                          return Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              for (var i = 0; i < roles.length; i++)
                                SizedBox(
                                  width: i == roles.length - 1 ? c.maxWidth : w,
                                  child: _Entrance3D(
                                    delayMs: 120 * i,
                                    child: _RoleCard(role: roles[i]),
                                  ),
                                ),
                            ],
                          );
                        }),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.lock_rounded, size: 14, color: _kDeep),
                          const SizedBox(width: 6),
                          Text('Vos données de santé sont protégées',
                              style: GoogleFonts.outfit(fontSize: 12.5, fontWeight: FontWeight.w600, color: _kDeep)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'En continuant, vous acceptez nos Conditions d\'utilisation\net notre Politique de confidentialité.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(fontSize: 11.5, color: _kMuted, height: 1.4),
                      ),
                      const SizedBox(height: 28),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Apparition en 3D : la carte bascule depuis l'arrière vers sa place.
class _Entrance3D extends StatelessWidget {
  const _Entrance3D({required this.child, required this.delayMs});
  final Widget child;
  final int delayMs;

  @override
  Widget build(BuildContext context) {
    final total = 650 + delayMs;
    final start = delayMs / total;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      builder: (context, v, child) {
        final t = Curves.easeOutBack.transform(((v - start) / (1 - start)).clamp(0.0, 1.0));
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0015)
              ..rotateX((1 - t) * 0.9)
              ..translateByDouble(0, (1 - t) * 30, 0, 1),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Carte de profil, avec inclinaison 3D au survol / à l'appui.
class _RoleCard extends StatefulWidget {
  const _RoleCard({required this.role});
  final _Role role;

  @override
  State<_RoleCard> createState() => _RoleCardState();
}

class _RoleCardState extends State<_RoleCard> {
  Offset _tilt = Offset.zero;
  bool _pressed = false;

  void _setTilt(Offset local, Size size) {
    setState(() => _tilt = Offset(
          (local.dx / size.width - 0.5) * 2,
          (local.dy / size.height - 0.5) * 2,
        ));
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.role;
    return LayoutBuilder(builder: (context, c) {
      final size = Size(c.maxWidth, 76);
      return MouseRegion(
        cursor: SystemMouseCursors.click,
        onHover: (e) => _setTilt(e.localPosition, size),
        onExit: (_) => setState(() => _tilt = Offset.zero),
        child: GestureDetector(
          onTapDown: (d) {
            _pressed = true;
            _setTilt(d.localPosition, size);
          },
          onTapCancel: () => setState(() {
            _pressed = false;
            _tilt = Offset.zero;
          }),
          onTapUp: (_) => setState(() {
            _pressed = false;
            _tilt = Offset.zero;
          }),
          onTap: () => context.pushNamed(r.route),
          child: TweenAnimationBuilder<Offset>(
            tween: Tween(end: _tilt),
            duration: const Duration(milliseconds: 180),
            builder: (context, t, child) => Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.002)
                ..rotateX(-t.dy * 0.12)
                ..rotateY(t.dx * 0.12)
                ..scaleByDouble(_pressed ? 0.97 : 1, _pressed ? 0.97 : 1, 1, 1),
              child: child,
            ),
            child: Container(
              height: 76,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: r.tint,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: r.accent.withValues(alpha: 0.18)),
                boxShadow: [
                  BoxShadow(
                    color: r.accent.withValues(alpha: 0.12 + _tilt.distance * 0.06),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(r.image, width: 50, height: 50, fit: BoxFit.cover),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w800, color: _kInk)),
                        Text(r.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(fontSize: 11.5, color: _kMuted)),
                      ],
                    ),
                  ),
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(color: r.accent, shape: BoxShape.circle),
                    child: const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 19),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _WavesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    void wave(double x0, double c1, double c2, double end, Color color) {
      final p = Path()
        ..moveTo(w * x0, 0)
        ..cubicTo(w * (x0 + 0.1), h * c1, w * (x0 + 0.25), h * c2, w, h * end)
        ..lineTo(w, 0)
        ..close();
      canvas.drawPath(p, Paint()..color = color);
    }

    wave(0.45, 0.35, 0.20, 0.75, const Color(0xFFD9F8E9));
    wave(0.60, 0.45, 0.30, 0.95, const Color(0xFFBCEFD6).withValues(alpha: 0.75));
    wave(0.75, 0.30, 0.25, 0.55, const Color(0xFFA0E6C2).withValues(alpha: 0.55));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PulsePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Path()
      ..moveTo(0, s.height * .5)
      ..lineTo(s.width * .28, s.height * .5)
      ..lineTo(s.width * .40, s.height * .95)
      ..lineTo(s.width * .52, s.height * .05)
      ..lineTo(s.width * .63, s.height * .9)
      ..lineTo(s.width * .73, s.height * .5)
      ..lineTo(s.width, s.height * .5);
    canvas.drawPath(
        p,
        Paint()
          ..color = Colors.white
          ..strokeWidth = 2.4
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SmilePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawPath(
        Path()
          ..moveTo(0, s.height * .1)
          ..quadraticBezierTo(s.width * .5, s.height, s.width, s.height * .1),
        Paint()
          ..color = _kLogo
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
