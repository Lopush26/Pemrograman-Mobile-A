import 'package:flutter/material.dart';

import '../models/scroll_models.dart';

/// Token warna terukur untuk estetika Tactile Editorial Utility (terang & gelap).
@immutable
class EditorialPalette extends ThemeExtension<EditorialPalette> {
  const EditorialPalette({
    required this.canvas,
    required this.surface,
    required this.recessed,
    required this.hairline,
    required this.hairlineStrong,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.inkMuted,
    required this.calm,
    required this.calmBg,
    required this.notice,
    required this.noticeBg,
    required this.strain,
    required this.strainBg,
    required this.locked,
    required this.lockedBg,
  });

  final Color canvas;
  final Color surface;
  final Color recessed;
  final Color hairline;
  final Color hairlineStrong;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color inkMuted;

  final Color calm;
  final Color calmBg;
  final Color notice;
  final Color noticeBg;
  final Color strain;
  final Color strainBg;
  final Color locked;
  final Color lockedBg;

  static const light = EditorialPalette(
    canvas: Color(0xFFF6F5F1),
    surface: Color(0xFFFCFBF8),
    recessed: Color(0xFFECEAE2),
    hairline: Color(0xFFDEDBD2),
    hairlineStrong: Color(0xFFC4C0B4),
    inkPrimary: Color(0xFF1B1C1A),
    inkSecondary: Color(0xFF5C5E57),
    inkMuted: Color(0xFF8B8D84),
    calm: Color(0xFF2F7A5B),
    calmBg: Color(0xFFEAF3EE),
    notice: Color(0xFFA6751E),
    noticeBg: Color(0xFFF7F0E1),
    strain: Color(0xFFC25634),
    strainBg: Color(0xFFF9EAE4),
    locked: Color(0xFF9E3333),
    lockedBg: Color(0xFFF5E5E5),
  );

  static const dark = EditorialPalette(
    canvas: Color(0xFF141513),
    surface: Color(0xFF1C1E1B),
    recessed: Color(0xFF242722),
    hairline: Color(0xFF2E312B),
    hairlineStrong: Color(0xFF43473F),
    inkPrimary: Color(0xFFECECE6),
    inkSecondary: Color(0xFFA3A69C),
    inkMuted: Color(0xFF6E7168),
    calm: Color(0xFF56A682),
    calmBg: Color(0xFF192922),
    notice: Color(0xFFD49E3B),
    noticeBg: Color(0xFF2B2416),
    strain: Color(0xFFE07855),
    strainBg: Color(0xFF2E1D17),
    locked: Color(0xFFD15858),
    lockedBg: Color(0xFF2D1818),
  );

  Color tierColor(ScrollTier tier) {
    switch (tier) {
      case ScrollTier.calm:
        return calm;
      case ScrollTier.notice:
        return notice;
      case ScrollTier.strain:
        return strain;
      case ScrollTier.locked:
        return locked;
    }
  }

  Color tierBackground(ScrollTier tier) {
    switch (tier) {
      case ScrollTier.calm:
        return calmBg;
      case ScrollTier.notice:
        return noticeBg;
      case ScrollTier.strain:
        return strainBg;
      case ScrollTier.locked:
        return lockedBg;
    }
  }

  @override
  EditorialPalette copyWith({
    Color? canvas,
    Color? surface,
    Color? recessed,
    Color? hairline,
    Color? hairlineStrong,
    Color? inkPrimary,
    Color? inkSecondary,
    Color? inkMuted,
    Color? calm,
    Color? calmBg,
    Color? notice,
    Color? noticeBg,
    Color? strain,
    Color? strainBg,
    Color? locked,
    Color? lockedBg,
  }) {
    return EditorialPalette(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      recessed: recessed ?? this.recessed,
      hairline: hairline ?? this.hairline,
      hairlineStrong: hairlineStrong ?? this.hairlineStrong,
      inkPrimary: inkPrimary ?? this.inkPrimary,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkMuted: inkMuted ?? this.inkMuted,
      calm: calm ?? this.calm,
      calmBg: calmBg ?? this.calmBg,
      notice: notice ?? this.notice,
      noticeBg: noticeBg ?? this.noticeBg,
      strain: strain ?? this.strain,
      strainBg: strainBg ?? this.strainBg,
      locked: locked ?? this.locked,
      lockedBg: lockedBg ?? this.lockedBg,
    );
  }

  @override
  EditorialPalette lerp(ThemeExtension<EditorialPalette>? other, double t) {
    if (other is! EditorialPalette) return this;
    return EditorialPalette(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      recessed: Color.lerp(recessed, other.recessed, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      hairlineStrong: Color.lerp(hairlineStrong, other.hairlineStrong, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      calm: Color.lerp(calm, other.calm, t)!,
      calmBg: Color.lerp(calmBg, other.calmBg, t)!,
      notice: Color.lerp(notice, other.notice, t)!,
      noticeBg: Color.lerp(noticeBg, other.noticeBg, t)!,
      strain: Color.lerp(strain, other.strain, t)!,
      strainBg: Color.lerp(strainBg, other.strainBg, t)!,
      locked: Color.lerp(locked, other.locked, t)!,
      lockedBg: Color.lerp(lockedBg, other.lockedBg, t)!,
    );
  }
}

/// Pembangun tema terang dan gelap dengan gaya hairline, ruang lega,
/// serta angka tabular konsisten.
class AppTheme {
  static const TextStyle tabularNumberBase = TextStyle(
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static EditorialPalette paletteOf(BuildContext context) {
    return Theme.of(context).extension<EditorialPalette>() ??
        EditorialPalette.light;
  }

  static ThemeData lightTheme() => _buildTheme(Brightness.light, EditorialPalette.light);
  static ThemeData darkTheme() => _buildTheme(Brightness.dark, EditorialPalette.dark);

  static ThemeData _buildTheme(Brightness brightness, EditorialPalette p) {
    final baseScheme = ColorScheme(
      brightness: brightness,
      primary: p.inkPrimary,
      onPrimary: p.surface,
      secondary: p.calm,
      onSecondary: p.surface,
      error: p.locked,
      onError: p.surface,
      surface: p.surface,
      onSurface: p.inkPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: baseScheme,
      scaffoldBackgroundColor: p.canvas,
      extensions: [p],
      dividerTheme: DividerThemeData(
        color: p.hairline,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.canvas,
        foregroundColor: p.inkPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: p.inkPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
        ),
        shape: Border(bottom: BorderSide(color: p.hairline, width: 1)),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: p.hairline, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.recessed,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: p.hairline, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: p.hairline, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: p.inkPrimary, width: 1.2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.inkPrimary,
          foregroundColor: p.surface,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.inkPrimary,
          backgroundColor: p.surface,
          elevation: 0,
          side: BorderSide(color: p.hairlineStrong, width: 1),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          color: p.inkPrimary,
          fontSize: 28,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.6,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        titleMedium: TextStyle(
          color: p.inkPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
        bodyMedium: TextStyle(
          color: p.inkPrimary,
          fontSize: 14,
          height: 1.45,
        ),
        bodySmall: TextStyle(
          color: p.inkSecondary,
          fontSize: 12.5,
          height: 1.4,
        ),
        labelSmall: TextStyle(
          color: p.inkMuted,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.9,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Kontainer kartu bergaya hairline editorial tanpa bayangan dekoratif.
class HairlineCard extends StatelessWidget {
  const HairlineCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.backgroundColor,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? p.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor ?? p.hairline, width: 1),
      ),
      padding: padding,
      child: child,
    );
  }
}
