import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';

/// One dot per empty a line carries (the `returnablePip` role of the
/// 2026-12-10 redesign): filled, she brings it back; a ring, a deposit is
/// charged for it. Returnables are always green (ADR-0037).
///
/// Read at a glance, not counted, so past [_maxPips] it draws nothing and the
/// words beside it carry the count.
class ReturnablePips extends StatelessWidget {
  const ReturnablePips({
    required this.brought,
    required this.charged,
    super.key,
  });

  final int brought;
  final int charged;

  /// Two crates' worth of bottles.
  static const int _maxPips = 24;

  @override
  Widget build(BuildContext context) {
    if (brought + charged > _maxPips) return const SizedBox.shrink();
    return ExcludeSemantics(
      child: Wrap(
        spacing: AppSpacing.xxs,
        runSpacing: AppSpacing.xxs,
        children: [
          for (var i = 0; i < brought; i++) const _Pip(filled: true),
          for (var i = 0; i < charged; i++) const _Pip(filled: false),
        ],
      ),
    );
  }
}

/// A legend's single pip.
class ReturnablePip extends StatelessWidget {
  const ReturnablePip({required this.filled, super.key});

  final bool filled;

  @override
  Widget build(BuildContext context) =>
      ExcludeSemantics(child: _Pip(filled: filled));
}

class _Pip extends StatelessWidget {
  const _Pip({required this.filled});

  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSpacing.pipSize,
      height: AppSpacing.pipSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? AppColors.returnable : AppColors.surface,
        border: filled
            ? null
            : Border.all(
                color: AppColors.returnable,
                width: AppSpacing.selectionOutlineWidth,
              ),
      ),
    );
  }
}
