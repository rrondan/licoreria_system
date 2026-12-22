import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/features/reports/presentation/widgets/atoms.dart';

/// Figures side by side, each a tile of the same width.
class FigureRow extends StatelessWidget {
  const FigureRow({required this.figures, super.key});

  /// Each one's name and value.
  final List<(String, String)> figures;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final (index, (label, value)) in figures.indexed) ...[
          if (index > 0) AppSpacing.horizontalMd,
          Expanded(
            child: FigureTile(label: label, value: value),
          ),
        ],
      ],
    );
  }
}
