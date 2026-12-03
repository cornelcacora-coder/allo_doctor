import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '/flutter_flow/flutter_flow_util.dart';

/// En-tête commun des pages de connexion et d'inscription :
/// barre verte avec le logo (comme l'accueil), vagues, badge ECG flottant en 3D.
class AuthHeader extends StatefulWidget {
  const AuthHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.roleLabel,
    this.roleIcon,
    this.onBack,
  });

  final String title;
  final String subtitle;
  final String? roleLabel;
  final IconData? roleIcon;
  final VoidCallback? onBack;

  static const background = Color(0xFFF2FAFA);

  @override
  State<AuthHeader> createState() => _AuthHeaderState();
}

class _AuthHeaderState extends State<AuthHeader> with SingleTickerProviderStateMixin {
  late final AnimationController _float =
      AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xFF0F8A7E), Color(0xFF139687)]),
          ),
          padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
          child: Row(
            children: [
              InkWell(
                customBorder: const CircleBorder(),
                onTap: widget.onBack ?? () => context.safePop(),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.arrow_back_rounded, color: Color(0xFF007560), size: 20),
                ),
              ),
              const SizedBox(width: 8),
              Image.asset('assets/images/Logo_Mini-removebg-preview.png', width: 42, height: 42),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: TextSpan(children: [
                        TextSpan(
                            text: 'Allô ',
                            style: GoogleFonts.outfit(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
                        TextSpan(
                            text: 'Docteur',
                            style: GoogleFonts.outfit(
                                color: const Color(0xFF10E891), fontSize: 19, fontWeight: FontWeight.w900)),
                      ]),
                    ),
                    Text('Votre santé, notre priorité',
                        style: GoogleFonts.outfit(color: const Color(0xCCFFFFFF), fontSize: 10.5)),
                  ],
                ),
              ),
              if (widget.roleLabel != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (widget.roleIcon != null) Icon(widget.roleIcon, color: Colors.white, size: 15),
                    const SizedBox(width: 5),
                    Text(widget.roleLabel!,
                        style: GoogleFonts.outfit(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                  ]),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 128,
          child: Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _Waves())),
              Positioned(
                right: 20,
                top: 18,
                child: AnimatedBuilder(
                  animation: _float,
                  builder: (context, child) {
                    final t = _float.value * 2 * math.pi;
                    return Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.002)
                        ..translateByDouble(0, math.sin(t) * 5, 0, 1)
                        ..rotateY(math.sin(t) * 0.45)
                        ..rotateX(math.cos(t) * 0.18),
                      child: child,
                    );
                  },
                  child: Container(
                    width: 58,
                    height: 58,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [Color(0xFF139687), Color(0xFF0F8A7E)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [BoxShadow(color: Color(0x550F8A7E), blurRadius: 16, offset: Offset(0, 7))],
                    ),
                    child: Center(
                      child: SizedBox(width: 28, height: 18, child: CustomPaint(painter: _Pulse())),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 96, 0),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOutCubic,
                  builder: (context, t, child) => Opacity(
                    opacity: t,
                    child: Transform(
                      alignment: Alignment.bottomLeft,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0015)
                        ..rotateX((1 - t) * 0.8),
                      child: child,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.title,
                          style: GoogleFonts.outfit(
                              fontSize: 25, fontWeight: FontWeight.w900, color: const Color(0xFF0D2B1F), height: 1.15)),
                      const SizedBox(height: 6),
                      Text(widget.subtitle,
                          style: GoogleFonts.outfit(fontSize: 13, color: const Color(0xFF56605B), height: 1.35)),
                      const SizedBox(height: 4),
                      SizedBox(width: 64, height: 8, child: CustomPaint(painter: _Smile())),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Waves extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    void wave(double x0, double c1, double c2, double end, Color color) {
      canvas.drawPath(
        Path()
          ..moveTo(w * x0, 0)
          ..cubicTo(w * (x0 + 0.1), h * c1, w * (x0 + 0.25), h * c2, w, h * end)
          ..lineTo(w, 0)
          ..close(),
        Paint()..color = color,
      );
    }

    wave(0.45, 0.35, 0.20, 0.75, const Color(0xFFD9F8E9));
    wave(0.60, 0.45, 0.30, 0.95, const Color(0xFFBCEFD6).withValues(alpha: 0.75));
    wave(0.75, 0.30, 0.25, 0.55, const Color(0xFFA0E6C2).withValues(alpha: 0.55));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Pulse extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawPath(
      Path()
        ..moveTo(0, s.height * .5)
        ..lineTo(s.width * .28, s.height * .5)
        ..lineTo(s.width * .40, s.height * .95)
        ..lineTo(s.width * .52, s.height * .05)
        ..lineTo(s.width * .63, s.height * .9)
        ..lineTo(s.width * .73, s.height * .5)
        ..lineTo(s.width, s.height * .5),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 2.3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Smile extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawPath(
      Path()
        ..moveTo(0, s.height * .1)
        ..quadraticBezierTo(s.width * .5, s.height, s.width, s.height * .1),
      Paint()
        ..color = const Color(0xFF1FA463)
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
