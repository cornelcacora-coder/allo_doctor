import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Fond commun des barres du haut : dégradé vert de l'accueil + vagues
/// qui ondulent doucement, avec le logo en filigrane qui pivote en 3D.
class HeaderWavesBackground extends StatefulWidget {
  const HeaderWavesBackground({super.key});

  @override
  State<HeaderWavesBackground> createState() => _HeaderWavesBackgroundState();
}

class _HeaderWavesBackgroundState extends State<HeaderWavesBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0F8A7E), Color(0xFF139687)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: ClipRect(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value * 2 * math.pi;
            return Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(painter: _Waves(t)),
                Positioned(
                  right: -14,
                  bottom: -18,
                  child: Opacity(
                    opacity: 0.10,
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.002)
                        ..rotateY(math.sin(t) * 0.6)
                        ..rotateX(math.cos(t) * 0.2),
                      child: ColorFiltered(
                        colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
                        child: Image.asset('assets/images/Logo_Mini-removebg-preview.png', width: 90, height: 90),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Waves extends CustomPainter {
  _Waves(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    void wave(double x0, double c1, double c2, double end, double alpha, double phase) {
      final d = math.sin(t + phase) * 0.06;
      canvas.drawPath(
        Path()
          ..moveTo(w * (x0 + d), 0)
          ..cubicTo(w * (x0 + 0.1), h * (c1 + d), w * (x0 + 0.25), h * (c2 - d), w, h * (end + d))
          ..lineTo(w, 0)
          ..close(),
        Paint()..color = Colors.white.withValues(alpha: alpha),
      );
    }

    wave(0.45, 0.45, 0.30, 0.95, 0.07, 0);
    wave(0.60, 0.55, 0.40, 1.10, 0.08, 1.4);
    wave(0.75, 0.40, 0.35, 0.70, 0.10, 2.8);
    // Vague basse côté gauche
    final d = math.sin(t + 0.7) * 0.05;
    canvas.drawPath(
      Path()
        ..moveTo(0, h * (0.70 + d))
        ..cubicTo(w * 0.15, h * (0.55 - d), w * 0.30, h * (0.95 + d), w * 0.50, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: 0.06),
    );
  }

  @override
  bool shouldRepaint(covariant _Waves old) => old.t != t;
}
