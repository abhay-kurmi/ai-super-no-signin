import 'package:flutter/material.dart';

class AiSuperColors {
  // Original AI SUPER Brand Palette
  static const Color deepNavy = Color(0xFF070B14);
  static const Color charcoal = Color(0xFF0B0F1A);
  static const Color graphite = Color(0xFF131A29);
  static const Color graphiteElevated = Color(0xFF1B2438);
  static const Color darkBorder = Color(0xFF243047);

  static const Color electricBlue = Color(0xFF3B82F6);
  static const Color royalPurple = Color(0xFF7C3AED);
  static const Color cyanAccent = Color(0xFF06B6D4);

  static const Color lightBg = Color(0xFFF8FAFC);
  static const Color lightSecondary = Color(0xFFF1F5F9);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightElevated = Color(0xFFEEF2F7);
  static const Color lightBorder = Color(0xFFCBD5E1);

  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [electricBlue, royalPurple, cyanAccent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient subtleHeroGradient = LinearGradient(
    colors: [Color(0xFF132145), Color(0xFF1F163D), Color(0xFF0C2233)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static Color accentFromHex(String hex) {
    try {
      final clean = hex.replaceAll('#', '');
      return Color(int.parse('FF$clean', radix: 16));
    } catch (_) {
      return electricBlue;
    }
  }
}

ThemeData buildAiSuperTheme({required Brightness brightness, Color? accent}) {
  final isDark = brightness == Brightness.dark;
  final primary = accent ?? AiSuperColors.electricBlue;
  final bg = isDark ? AiSuperColors.deepNavy : AiSuperColors.lightBg;
  final surface = isDark ? AiSuperColors.graphite : AiSuperColors.lightSurface;
  final surfaceAlt =
      isDark ? AiSuperColors.graphiteElevated : AiSuperColors.lightElevated;
  final border = isDark ? AiSuperColors.darkBorder : AiSuperColors.lightBorder;
  final onSurface = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
  final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);

  final scheme = ColorScheme(
    brightness: brightness,
    primary: primary,
    onPrimary: Colors.white,
    secondary: AiSuperColors.royalPurple,
    onSecondary: Colors.white,
    tertiary: AiSuperColors.cyanAccent,
    onTertiary: Colors.white,
    error: AiSuperColors.error,
    onError: Colors.white,
    surface: surface,
    onSurface: onSurface,
    surfaceContainerHighest: surfaceAlt,
    outline: border,
    outlineVariant: border.withValues(alpha: 0.6),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    cardColor: surface,
    dividerColor: border,
    appBarTheme: AppBarTheme(
      backgroundColor: isDark ? AiSuperColors.charcoal : AiSuperColors.lightSurface,
      foregroundColor: onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: onSurface,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: border),
      ),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surfaceAlt,
      hintStyle: TextStyle(color: muted, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: primary, width: 1.5),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: onSurface,
        side: BorderSide(color: border),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: surfaceAlt,
      side: BorderSide(color: border),
      labelStyle: TextStyle(color: onSurface, fontSize: 12, fontWeight: FontWeight.w500),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
    textTheme: TextTheme(
      headlineLarge: TextStyle(
        color: onSurface,
        fontSize: 30,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
      ),
      headlineMedium: TextStyle(
        color: onSurface,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
      titleLarge: TextStyle(
        color: onSurface,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
      titleMedium: TextStyle(
        color: onSurface,
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: TextStyle(color: onSurface, fontSize: 15, height: 1.55),
      bodyMedium: TextStyle(color: muted, fontSize: 13.5, height: 1.45),
      labelSmall: TextStyle(color: muted, fontSize: 11, fontWeight: FontWeight.w600),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: isDark ? AiSuperColors.charcoal : AiSuperColors.lightSurface,
      indicatorColor: primary.withValues(alpha: isDark ? 0.22 : 0.12),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 11.5,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? primary : muted,
        );
      }),
    ),
  );
}
