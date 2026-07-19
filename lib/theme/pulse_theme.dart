import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Semantic chat colors — never hardcode in widgets; use Theme.of(context).extension.
@immutable
class ChatColors extends ThemeExtension<ChatColors> {
  const ChatColors({
    required this.bubbleMineStart,
    required this.bubbleMineEnd,
    required this.bubbleTheirs,
    required this.bubbleTheirsBorder,
    required this.composerBg,
    required this.composerField,
    required this.dateChipBg,
    required this.online,
    required this.readReceipt,
    required this.wallpaperTint,
    required this.selectionBg,
  });

  final Color bubbleMineStart;
  final Color bubbleMineEnd;
  final Color bubbleTheirs;
  final Color bubbleTheirsBorder;
  final Color composerBg;
  final Color composerField;
  final Color dateChipBg;
  final Color online;
  final Color readReceipt;
  final Color wallpaperTint;
  final Color selectionBg;

  static ChatColors of(BuildContext context) =>
      Theme.of(context).extension<ChatColors>() ?? ChatColors.dark;

  static const dark = ChatColors(
    bubbleMineStart: Color(0xFFE84A7A),
    bubbleMineEnd: Color(0xFFD4A574),
    bubbleTheirs: Color(0xFF1C1E22),
    bubbleTheirsBorder: Color(0xFF2F3136),
    composerBg: Color(0xFF0F0F10),
    composerField: Color(0xFF17181A),
    dateChipBg: Color(0xFF25272B),
    online: Color(0xFF34D399),
    readReceipt: Color(0xFF7DD3FC),
    wallpaperTint: Color(0x66000000),
    selectionBg: Color(0x33E84A7A),
  );

  static const light = ChatColors(
    bubbleMineStart: Color(0xFFE84A7A),
    bubbleMineEnd: Color(0xFFC83C67),
    bubbleTheirs: Color(0xFFF3F4F6),
    bubbleTheirsBorder: Color(0xFFE5E7EB),
    composerBg: Color(0xFFF8F9FB),
    composerField: Color(0xFFFFFFFF),
    dateChipBg: Color(0xFFE8EAED),
    online: Color(0xFF059669),
    readReceipt: Color(0xFF0284C7),
    wallpaperTint: Color(0x14E84A7A),
    selectionBg: Color(0x22E84A7A),
  );

  @override
  ChatColors copyWith({
    Color? bubbleMineStart,
    Color? bubbleMineEnd,
    Color? bubbleTheirs,
    Color? bubbleTheirsBorder,
    Color? composerBg,
    Color? composerField,
    Color? dateChipBg,
    Color? online,
    Color? readReceipt,
    Color? wallpaperTint,
    Color? selectionBg,
  }) {
    return ChatColors(
      bubbleMineStart: bubbleMineStart ?? this.bubbleMineStart,
      bubbleMineEnd: bubbleMineEnd ?? this.bubbleMineEnd,
      bubbleTheirs: bubbleTheirs ?? this.bubbleTheirs,
      bubbleTheirsBorder: bubbleTheirsBorder ?? this.bubbleTheirsBorder,
      composerBg: composerBg ?? this.composerBg,
      composerField: composerField ?? this.composerField,
      dateChipBg: dateChipBg ?? this.dateChipBg,
      online: online ?? this.online,
      readReceipt: readReceipt ?? this.readReceipt,
      wallpaperTint: wallpaperTint ?? this.wallpaperTint,
      selectionBg: selectionBg ?? this.selectionBg,
    );
  }

  @override
  ChatColors lerp(ThemeExtension<ChatColors>? other, double t) {
    if (other is! ChatColors) return this;
    return ChatColors(
      bubbleMineStart: Color.lerp(bubbleMineStart, other.bubbleMineStart, t)!,
      bubbleMineEnd: Color.lerp(bubbleMineEnd, other.bubbleMineEnd, t)!,
      bubbleTheirs: Color.lerp(bubbleTheirs, other.bubbleTheirs, t)!,
      bubbleTheirsBorder: Color.lerp(bubbleTheirsBorder, other.bubbleTheirsBorder, t)!,
      composerBg: Color.lerp(composerBg, other.composerBg, t)!,
      composerField: Color.lerp(composerField, other.composerField, t)!,
      dateChipBg: Color.lerp(dateChipBg, other.dateChipBg, t)!,
      online: Color.lerp(online, other.online, t)!,
      readReceipt: Color.lerp(readReceipt, other.readReceipt, t)!,
      wallpaperTint: Color.lerp(wallpaperTint, other.wallpaperTint, t)!,
      selectionBg: Color.lerp(selectionBg, other.selectionBg, t)!,
    );
  }
}

/// Legacy static tokens kept for non-chat screens during migration.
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
  static ThemeData dark({Color? seed}) => _build(
        brightness: Brightness.dark,
        scaffold: const Color(0xFF0F0F10),
        surface: const Color(0xFF17181A),
        onSurface: Colors.white,
        onVariant: const Color(0xFFB0B3BA),
        border: const Color(0xFF2F3136),
        chat: ChatColors.dark,
        seed: seed,
      );

  static ThemeData light({Color? seed}) => _build(
        brightness: Brightness.light,
        scaffold: const Color(0xFFF8F9FB),
        surface: Colors.white,
        onSurface: const Color(0xFF111827),
        onVariant: const Color(0xFF6B7280),
        border: const Color(0xFFE5E7EB),
        chat: ChatColors.light,
        seed: seed,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color scaffold,
    required Color surface,
    required Color onSurface,
    required Color onVariant,
    required Color border,
    required ChatColors chat,
    Color? seed,
  }) {
    final isDark = brightness == Brightness.dark;
    final primary = seed ?? PulseColors.primary;
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: scaffold,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: primary,
        onPrimary: Colors.white,
        secondary: PulseColors.accent,
        onSecondary: Colors.white,
        error: PulseColors.error,
        onError: Colors.white,
        surface: surface,
        onSurface: onSurface,
        onSurfaceVariant: onVariant,
        outline: border,
      ),
    );

    final body = GoogleFonts.interTextTheme(base.textTheme).apply(
      bodyColor: onSurface,
      displayColor: onSurface,
    );
    final headline = GoogleFonts.plusJakartaSansTextTheme(body);

    return base.copyWith(
      textTheme: headline,
      extensions: [chat],
      appBarTheme: AppBarTheme(
        backgroundColor: scaffold,
        foregroundColor: onSurface,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: onSurface,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF17181A) : Colors.white,
        hintStyle: TextStyle(color: onVariant),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      dividerColor: border,
      popupMenuTheme: PopupMenuThemeData(
        color: surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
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
