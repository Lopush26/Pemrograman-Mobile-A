import 'package:flutter/material.dart';

import '../models/scroll_models.dart';

/// Token warna adaptif untuk estetika Tactile Editorial Utility (terang & gelap).
/// Menghindari hitam/putih mutlak dan neon glow, mengutamakan kontras tenang & terukur.
@immutable
class EditorialPalette extends ThemeExtension<EditorialPalette> {
  const EditorialPalette({
    required this.canvas,
    required this.surface,
    required this.recessed,
    required this.hairline,
    required this.hairlineStrong,
    required this.bevelHighlight,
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
  final Color bevelHighlight;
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
    canvas: Color(0xFFF7F6F2),
    surface: Color(0xFFFFFFFF),
    recessed: Color(0xFFEFECE6),
    hairline: Color(0xFFE0DDD4),
    hairlineStrong: Color(0xFFC2BDB0),
    bevelHighlight: Color(0xFFFFFFFF),
    inkPrimary: Color(0xFF1A1C19),
    inkSecondary: Color(0xFF5A5D56),
    inkMuted: Color(0xFF8A8D84),
    calm: Color(0xFF2B7A5B),
    calmBg: Color(0xFFE8F3EE),
    notice: Color(0xFFB27816),
    noticeBg: Color(0xFFF9F1E0),
    strain: Color(0xFFC45533),
    strainBg: Color(0xFFFAEAE4),
    locked: Color(0xFFA63434),
    lockedBg: Color(0xFFF7E5E5),
  );

  static const dark = EditorialPalette(
    canvas: Color(0xFF121417),
    surface: Color(0xFF1A1D22),
    recessed: Color(0xFF22262D),
    hairline: Color(0xFF2C313A),
    hairlineStrong: Color(0xFF3E4552),
    bevelHighlight: Color(0xFF282D36),
    inkPrimary: Color(0xFFE6E8EB),
    inkSecondary: Color(0xFF9AA0A9),
    inkMuted: Color(0xFF686E78),
    calm: Color(0xFF52A882),
    calmBg: Color(0xFF172922),
    notice: Color(0xFFD9A03B),
    noticeBg: Color(0xFF2C2415),
    strain: Color(0xFFE27956),
    strainBg: Color(0xFF2F1D17),
    locked: Color(0xFFD45B5B),
    lockedBg: Color(0xFF2E181A),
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
    Color? bevelHighlight,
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
      bevelHighlight: bevelHighlight ?? this.bevelHighlight,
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
      bevelHighlight: Color.lerp(bevelHighlight, other.bevelHighlight, t)!,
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

/// Pembangun tema terang dan gelap dengan gaya hairline, kedalaman bertingkat,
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
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
        shape: Border(bottom: BorderSide(color: p.hairline, width: 1)),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: p.hairline, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.recessed,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: p.hairline, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: p.hairline, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: p.inkPrimary, width: 1.3),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.inkPrimary,
          foregroundColor: p.surface,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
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
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          color: p.inkPrimary,
          fontSize: 30,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.8,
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
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Kontainer kartu bergaya Tactile Editorial Utility dengan kedalaman halus,
/// garis batas 1px, dan micro-bevel atas tanpa bayangan berlebihan.
class HairlineCard extends StatelessWidget {
  const HairlineCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.backgroundColor,
    this.borderColor,
    this.accentStripColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? accentStripColor;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: backgroundColor ?? p.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: borderColor ?? p.hairline,
          width: 1,
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: p.inkPrimary.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (accentStripColor != null)
              Container(
                height: 3,
                color: accentStripColor,
              ),
            Padding(
              padding: padding,
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

/// Badge status ringkas dengan garis batas 1px agar mudah dipindai cepat.
class TactileBadge extends StatelessWidget {
  const TactileBadge({
    super.key,
    required this.label,
    required this.color,
    required this.backgroundColor,
    this.dot = false,
  });

  final String label;
  final Color color;
  final Color backgroundColor;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.3,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
