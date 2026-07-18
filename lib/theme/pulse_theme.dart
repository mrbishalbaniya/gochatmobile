import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class PulseColors {
  static const primary = Color(0xFFE84A7A);
  static const primaryContainer = Color(0xFFC83C67);
  static const accent = Color(0xFFD4A574);
  static const love = Color(0xFFFF4D6D);
  static const background = Color(0xFF0F0F10);
  static const surface = Color(0xFF17181A);
  static const surfaceLow = Color(0xFF151618);
  static const surfaceHigh = Color(0xFF25272B);
  static const secondary = Color(0xFF17181A);
  static const onSurface = Color(0xFFFFFFFF);
  static const onSurfaceVariant = Color(0xFFB0B3BA);
  static const border = Color(0xFF2F3136);
  static const error = Color(0xFFEF4444);
  static const online = Color(0xFF34D399);
  static const readBlue = Color(0xFF7DD3FC);
}

class PulseTheme {
  static ThemeData dark() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: PulseColors.background,
      colorScheme: const ColorScheme.dark(
        primary: PulseColors.primary,
        secondary: PulseColors.accent,
        surface: PulseColors.surface,
        error: PulseColors.error,
        onPrimary: Colors.white,
        onSurface: PulseColors.onSurface,
      ),
    );

    final body = GoogleFonts.interTextTheme(base.textTheme).apply(
      bodyColor: PulseColors.onSurface,
      displayColor: PulseColors.onSurface,
    );
    final headline = GoogleFonts.plusJakartaSansTextTheme(body);

    return base.copyWith(
      textTheme: headline,
      appBarTheme: AppBarTheme(
        backgroundColor: PulseColors.background,
        foregroundColor: PulseColors.onSurface,
        elevation: 0,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: PulseColors.onSurface,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: PulseColors.secondary,
        hintStyle: const TextStyle(color: PulseColors.onSurfaceVariant),
        labelStyle: const TextStyle(color: PulseColors.onSurfaceVariant),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: PulseColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: PulseColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: PulseColors.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      dividerColor: PulseColors.border,
    );
  }

  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [PulseColors.primary, PulseColors.accent],
  );

  static const brandGradientWide = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [PulseColors.primary, PulseColors.love, PulseColors.accent],
  );
}
