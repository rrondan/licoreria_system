import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';

import '../../tool/contrast_palette.dart';

/// ADR-0037's contrast tables are `tool/measure_contrast.dart`'s output, and
/// the tool reads [DayPalette], a copy of AppColors it needs because it runs
/// without Flutter. This keeps the copy honest (PR #3 review S11): change a
/// token, and this fails until the palette, and then the tables, follow.
void main() {
  final pairs = <String, (Color, int)>{
    'background': (AppColors.background, DayPalette.background),
    'surface': (AppColors.surface, DayPalette.surface),
    'surfaceMuted': (AppColors.surfaceMuted, DayPalette.surfaceMuted),
    'textPrimary': (AppColors.textPrimary, DayPalette.textPrimary),
    'textSecondary': (AppColors.textSecondary, DayPalette.textSecondary),
    'textMuted': (AppColors.textMuted, DayPalette.textMuted),
    'borderStrong': (AppColors.borderStrong, DayPalette.borderStrong),
    'textDisabled': (AppColors.textDisabled, DayPalette.textDisabled),
    'primary': (AppColors.primary, DayPalette.primary),
    'primaryDark': (AppColors.primaryDark, DayPalette.primaryDark),
    'primaryLight': (AppColors.primaryLight, DayPalette.primaryLight),
    'info': (AppColors.info, DayPalette.info),
    'linkHover': (AppColors.linkHover, DayPalette.linkHover),
    'infoSurface': (AppColors.infoSurface, DayPalette.infoSurface),
    'corn': (AppColors.corn, DayPalette.corn),
    'textOnPrimary': (AppColors.textOnPrimary, DayPalette.textOnPrimary),
    'success': (AppColors.success, DayPalette.success),
    'successSurface': (AppColors.successSurface, DayPalette.successSurface),
    'warning': (AppColors.warning, DayPalette.warning),
    'warningSurface': (AppColors.warningSurface, DayPalette.warningSurface),
    'danger': (AppColors.danger, DayPalette.danger),
    'dangerSurface': (AppColors.dangerSurface, DayPalette.dangerSurface),
    'n0': (AppColors.n0, DayPalette.n0),
    'n100': (AppColors.n100, DayPalette.n100),
    'n200': (AppColors.n200, DayPalette.n200),
    'n900': (AppColors.n900, DayPalette.n900),
    'textOnDark': (AppColors.textOnDark, DayPalette.textOnDark),
  };

  for (final MapEntry(key: token, value: (color, copy)) in pairs.entries) {
    test('$token matches AppColors', () {
      final argb = color.toARGB32();
      // Every measured token is opaque: a ratio over a translucent colour
      // depends on what is under it, which the tool does not model.
      expect(argb >> 24, 0xFF, reason: '$token is not opaque');
      expect(
        argb & 0xFFFFFF,
        copy,
        reason:
            '$token: AppColors has '
            '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}',
      );
    });
  }
}
