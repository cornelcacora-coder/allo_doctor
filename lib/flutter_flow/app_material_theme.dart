import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Thème Material commun à toute l'application, construit sur les couleurs de base Allô Docteur.
/// Tous les widgets Material (boutons, champs, cartes, puces, dialogues, barres) en héritent,
/// ce qui harmonise les écrans sans toucher à chacun.
class AppPalette {
  static const primary = Color(0xFF007560); // vert Allô Docteur
  static const secondary = Color(0xFF00A884); // vert clair (actions positives)
  static const tertiary = Color(0xFF0F8A7E); // teal
  static const soft = Color(0xFFE8F5F0); // fond doux
  static const border = Color(0xFFD8EFE8);
  static const textDark = Color(0xFF0D2B1F);
  static const textMuted = Color(0xFF56605B);
  static const bgLight = Color(0xFFF7FAF9);
  static const danger = Color(0xFFE53935);
  static const warning = Color(0xFFE67E22);
}

ThemeData buildAppTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: AppPalette.primary,
    brightness: brightness,
    primary: dark ? const Color(0xFF4A8D72) : AppPalette.primary,
    secondary: AppPalette.secondary,
    tertiary: AppPalette.tertiary,
    error: AppPalette.danger,
    surface: dark ? const Color(0xFF1D2D26) : Colors.white,
  );
  final text = GoogleFonts.outfitTextTheme(
    dark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
  );
  final radius = BorderRadius.circular(12);
  final border = dark ? const Color(0xFF2E3E38) : AppPalette.border;

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    textTheme: text,
    scaffoldBackgroundColor: dark ? const Color(0xFF0B1410) : AppPalette.bgLight,
    splashFactory: InkSparkle.splashFactory,
    visualDensity: VisualDensity.standard,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
    }),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? const Color(0xFF1D2D26) : AppPalette.primary,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 2,
      centerTitle: false,
      titleTextStyle: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppPalette.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(48, 46),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppPalette.primary,
        minimumSize: const Size(48, 46),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: dark ? Colors.white : AppPalette.primary,
        minimumSize: const Size(48, 44),
        side: BorderSide(color: dark ? border : AppPalette.primary.withValues(alpha: 0.5)),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: dark ? const Color(0xFF81B2A3) : AppPalette.primary,
        textStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppPalette.primary,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF16231D) : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: GoogleFonts.outfit(color: AppPalette.textMuted.withValues(alpha: 0.8), fontSize: 13.5),
      labelStyle: GoogleFonts.outfit(color: AppPalette.textMuted),
      border: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: border)),
      enabledBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: border)),
      focusedBorder: OutlineInputBorder(
          borderRadius: radius, borderSide: const BorderSide(color: AppPalette.primary, width: 1.6)),
      errorBorder: OutlineInputBorder(borderRadius: radius, borderSide: const BorderSide(color: AppPalette.danger)),
    ),
    cardTheme: CardThemeData(
      color: dark ? const Color(0xFF1D2D26) : Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: border)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: dark ? const Color(0xFF1D2D26) : Colors.white,
      selectedColor: AppPalette.primary,
      secondarySelectedColor: AppPalette.primary,
      side: BorderSide(color: border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      labelStyle: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w500),
      secondaryLabelStyle: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
      checkmarkColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: dark ? const Color(0xFF1D2D26) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: GoogleFonts.outfit(
          fontSize: 17, fontWeight: FontWeight.w700, color: dark ? Colors.white : AppPalette.textDark),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: dark ? const Color(0xFF1D2D26) : Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppPalette.textDark,
      contentTextStyle: GoogleFonts.outfit(color: Colors.white, fontSize: 13.5),
      shape: RoundedRectangleBorder(borderRadius: radius),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: dark ? Colors.white : AppPalette.primary,
      unselectedLabelColor: AppPalette.textMuted,
      indicatorColor: AppPalette.primary,
      indicatorSize: TabBarIndicatorSize.label,
      labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w700),
      unselectedLabelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w500),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: dark ? const Color(0xFF81B2A3) : AppPalette.primary,
      shape: RoundedRectangleBorder(borderRadius: radius),
    ),
    dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppPalette.secondary : null),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppPalette.primary : null),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppPalette.primary : null),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppPalette.primary),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: AppPalette.textDark, borderRadius: BorderRadius.circular(8)),
      textStyle: GoogleFonts.outfit(color: Colors.white, fontSize: 12),
    ),
  );
}
