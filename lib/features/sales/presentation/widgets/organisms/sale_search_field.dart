import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/atoms.dart';

/// The one field of the sales screen: the scanner types into it, and so does
/// she when the code will not read (BR-08, BR-92).
///
/// It keeps the focus for the whole sale. Its [focusNode] carries the screen's
/// key handling (arrows, `+`, `−`, Supr, Esc), which runs before the field
/// inserts anything.
class SaleSearchField extends StatelessWidget {
  const SaleSearchField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onSubmitted,
    this.quantity,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  /// The `6*` typed in front of the code, shown as a chip at the end of the
  /// field so she sees what Enter will add (2026-12-10 redesign).
  final int? quantity;

  /// A name, or a barcode with a quantity in front: room for both, never a
  /// counter (BR-119's limits are for what is stored, and this is not).
  static const int _maxLength = TextLimits.name + TextLimits.barcode;

  /// Always San Blas and 2 px: the field is where the scanner types, so it
  /// looks focused even while a dialog holds the focus.
  static const OutlineInputBorder _border = OutlineInputBorder(
    borderRadius: AppSpacing.borderRadiusMd,
    borderSide: BorderSide(
      color: AppColors.focus,
      width: AppSpacing.selectionOutlineWidth,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: true,
      // On Windows a click anywhere else takes the focus away, and the route
      // forgets the field: after a menu or a question the next scan was lost.
      onTapOutside: (_) {},
      inputFormatters: [LengthLimitingTextInputFormatter(_maxLength)],
      decoration: InputDecoration(
        labelText: SalesStrings.searchLabel,
        hintText: SalesStrings.searchHint,
        prefixIcon: const Icon(Icons.qr_code_scanner),
        enabledBorder: _border,
        focusedBorder: _border,
        suffixIcon: switch (quantity) {
          final count? => Padding(
            padding: AppSpacing.horizontalPaddingMd,
            child: SaleChip.quantity(
              label: AppStrings.replace(SalesStrings.quantityChip, {
                'count': '$count',
              }),
            ),
          ),
          null => null,
        },
        suffixIconConstraints: const BoxConstraints(),
      ),
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      // Without it, Enter would take the focus away after every scan.
      onEditingComplete: () {},
    );
  }
}
