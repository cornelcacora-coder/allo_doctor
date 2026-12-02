import 'package:flutter/material.dart';
import '/main.dart';

/// Bouton compact permettant de basculer entre le mode Sombre et le mode Clair.
/// Uniquement une icône (soleil / lune) sans texte pour une intégration discrète.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({
    super.key,
    this.color,
    this.size = 20.0,
    this.onTap,
  });

  final Color? color;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultColor = isDark ? const Color(0xFFFFC107) : const Color(0xFF0F7A63);
    final iconColor = color ?? defaultColor;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          final targetMode = isDark ? ThemeMode.light : ThemeMode.dark;
          MyApp.of(context).setThemeMode(targetMode);
          if (onTap != null) onTap!();
        },
        child: Padding(
          padding: const EdgeInsets.all(4.0),
          child: Icon(
            isDark ? Icons.wb_sunny_rounded : Icons.nightlight_round,
            key: ValueKey<bool>(isDark),
            size: size,
            color: iconColor,
          ),
        ),
      ),
    );
  }
}
