import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/presentation/widgets/atoms.dart';

/// The numeric pad: 1–9, then 0 and delete. Disabled as a whole while a PIN is
/// being checked, so a fifth press cannot start a second check.
class PinPad extends StatelessWidget {
  const PinPad({
    required this.onDigit,
    required this.onDelete,
    this.enabled = true,
    super.key,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;
  final bool enabled;

  static const List<List<String?>> _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    [null, '0', null],
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (index, row) in _rows.indexed) ...[
          if (index > 0) AppSpacing.verticalMd,
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (column, digit) in row.indexed) ...[
                if (column > 0) AppSpacing.horizontalMd,
                if (digit != null)
                  PinKey(
                    digit: digit,
                    onPressed: enabled ? () => onDigit(digit) : null,
                  )
                else if (column == row.length - 1)
                  PinKey(
                    icon: Icons.backspace_outlined,
                    semanticLabel: UsersStrings.deletePinDigit,
                    onPressed: enabled ? onDelete : null,
                  )
                else
                  const SizedBox.square(dimension: AppSpacing.pinKeySize),
              ],
            ],
          ),
        ],
      ],
    );
  }
}
