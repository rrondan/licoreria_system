import 'package:flutter/widgets.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';

/// The tocapu stripe: teja, maíz, San Blas and cal, repeating under the
/// shell's dark bar — the identity's only decorative element (ADR-0037).
///
/// Inspired by the geometric bands of Andean textiles, kept to one thin line
/// on purpose: no folklore motifs anywhere else. Until 2026-12-10 the white
/// app bar painted it as its shape border; the persistent shell (ADR-0013)
/// draws it once, under the tabs, for every signed-in screen.
class TocapuStripe extends StatelessWidget {
  const TocapuStripe({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: AppSpacing.tocapuStripeHeight,
      width: double.infinity,
      child: CustomPaint(painter: _TocapuPainter()),
    );
  }
}

class _TocapuPainter extends CustomPainter {
  const _TocapuPainter();

  /// One width per colour in [AppColors.tocapuStripe]: wide, narrow, wide,
  /// narrow — the rhythm the design draws (14 · 6 · 14 · 6).
  static const List<double> segmentWidths = [
    AppSpacing.lg - AppSpacing.xxxs,
    AppSpacing.xs,
    AppSpacing.lg - AppSpacing.xxxs,
    AppSpacing.xs,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    var left = 0.0;
    var index = 0;
    while (left < size.width) {
      final slot = index % AppColors.tocapuStripe.length;
      final right = left + segmentWidths[slot];
      paint.color = AppColors.tocapuStripe[slot];
      canvas.drawRect(
        Rect.fromLTRB(
          left,
          0,
          right < size.width ? right : size.width,
          size.height,
        ),
        paint,
      );
      left = right;
      index++;
    }
  }

  @override
  bool shouldRepaint(_TocapuPainter oldDelegate) => false;
}
