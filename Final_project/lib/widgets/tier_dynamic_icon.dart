import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../models/scroll_models.dart';
import '../theme/app_theme.dart';

/// Widget ikon presisi yang berubah bentuk simbol, busur progres,
/// dan warna semantik secara bertahap sesuai 4 tingkatan ScrollTier.
class TierDynamicIcon extends StatelessWidget {
  const TierDynamicIcon({
    super.key,
    required this.tier,
    required this.progress,
    this.size = 44,
  });

  final ScrollTier tier;
  final double progress;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final accent = p.tierColor(tier);
    final bg = p.tierBackground(tier);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: accent.withValues(alpha: 0.45), width: 1),
      ),
      child: CustomPaint(
        painter: _TierGlyphPainter(
          tier: tier,
          progress: progress.clamp(0.0, 1.0),
          accentColor: accent,
          trackColor: p.hairline,
        ),
      ),
    );
  }
}

/// Pratinjau pill indikator mengambang (Floating Counter) yang menampilkan
/// ikon dinamis + angka tabular + status tier secara ringkas.
class FloatingStatusBadge extends StatelessWidget {
  const FloatingStatusBadge({
    super.key,
    required this.tier,
    required this.progress,
    required this.sessionCount,
    required this.sessionLimit,
    this.isLocked = false,
    this.pendingChallenge = false,
  });

  final ScrollTier tier;
  final double progress;
  final int sessionCount;
  final int sessionLimit;
  final bool isLocked;
  final bool pendingChallenge;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final accent = p.tierColor(tier);

    final statusText = isLocked
        ? 'TERKUNCI'
        : pendingChallenge
            ? 'JEDA $sessionCount'
            : '$sessionCount/$sessionLimit';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: p.recessed,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: accent.withValues(alpha: 0.55), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TierDynamicIcon(
            tier: tier,
            progress: progress,
            size: 24,
          ),
          const SizedBox(width: 8),
          Text(
            statusText,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: p.inkPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _TierGlyphPainter extends CustomPainter {
  _TierGlyphPainter({
    required this.tier,
    required this.progress,
    required this.accentColor,
    required this.trackColor,
  });

  final ScrollTier tier;
  final double progress;
  final Color accentColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final dim = math.min(size.width, size.height);
    final center = Offset(size.width / 2, size.height / 2);
    final strokeWidth = math.max(2.0, dim * 0.085);
    final radius = (dim / 2) - strokeWidth * 1.4;

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = trackColor;

    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = accentColor;

    final fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = accentColor;

    canvas.drawCircle(center, radius, trackPaint);
    final sweep = math.max(0.22, progress * math.pi * 2);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      arcPaint,
    );

    switch (tier) {
      case ScrollTier.calm:
        canvas.drawCircle(center, dim * 0.11, fillPaint);
        break;
      case ScrollTier.notice:
        final pivot = Offset(center.dx, center.dy + dim * 0.07);
        final tip = Offset(center.dx + dim * 0.17, center.dy - dim * 0.15);
        canvas.drawLine(pivot, tip, arcPaint);
        canvas.drawCircle(pivot, dim * 0.065, fillPaint);
        break;
      case ScrollTier.strain:
        canvas.drawLine(
          Offset(center.dx, center.dy - dim * 0.17),
          Offset(center.dx, center.dy + dim * 0.04),
          arcPaint,
        );
        canvas.drawCircle(
          Offset(center.dx, center.dy + dim * 0.16),
          dim * 0.055,
          fillPaint,
        );
        break;
      case ScrollTier.locked:
        final bodyW = dim * 0.34;
        final bodyH = dim * 0.26;
        final bodyRect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(center.dx, center.dy + dim * 0.08),
            width: bodyW,
            height: bodyH,
          ),
          const Radius.circular(2.5),
        );
        canvas.drawRRect(bodyRect, fillPaint);

        final shackleRect = Rect.fromCenter(
          center: Offset(center.dx, center.dy - dim * 0.06),
          width: bodyW * 0.64,
          height: bodyH * 0.88,
        );
        canvas.drawArc(shackleRect, math.pi, math.pi, false, arcPaint);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _TierGlyphPainter oldDelegate) {
    return oldDelegate.tier != tier ||
        oldDelegate.progress != progress ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.trackColor != trackColor;
  }
}
