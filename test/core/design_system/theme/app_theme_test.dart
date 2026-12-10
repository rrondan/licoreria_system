import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/theme/app_theme.dart';

void main() {
  group('AppTheme.lightTheme', () {
    test('should map the tokens onto the Material colour scheme', () {
      // Arrange & Act
      final theme = AppTheme.lightTheme;

      // Assert
      // ADR-0010 keeps both mechanisms: widgets reading Theme.of(context) and
      // widgets reading AppColors must land on the same palette, or the design
      // system quietly forks in two.
      expect(theme.colorScheme.primary, AppColors.primary);
      expect(theme.colorScheme.surface, AppColors.surface);
      expect(theme.colorScheme.error, AppColors.danger);
      expect(theme.scaffoldBackgroundColor, AppColors.background);
      expect(theme.brightness, Brightness.light);
      expect(theme.useMaterial3, isTrue);
    });

    test('should map the typography tokens onto the text theme', () {
      // Arrange & Act
      final theme = AppTheme.lightTheme;

      // Assert
      // Compared field by field rather than whole: ThemeData merges the supplied
      // TextTheme with the platform's default typography, which attaches a
      // debugLabel and an explicit decoration. Asserting on equality would fail on
      // those two and say nothing about whether the tokens arrived.
      void expectMatches(TextStyle? actual, TextStyle expected, String role) {
        expect(actual?.fontSize, expected.fontSize, reason: '$role size');
        expect(actual?.fontWeight, expected.fontWeight, reason: '$role weight');
        expect(actual?.color, expected.color, reason: '$role colour');
        expect(actual?.height, expected.height, reason: '$role height');
      }

      expectMatches(theme.textTheme.bodyMedium, AppTextStyles.body, 'body');
      expectMatches(
        theme.textTheme.titleLarge,
        AppTextStyles.sectionTitle,
        'sectionTitle',
      );
      expectMatches(
        theme.textTheme.headlineSmall,
        AppTextStyles.pageTitle,
        'pageTitle',
      );
    });

    test('should resolve a distinct background on hover, because desktop has a '
        'mouse', () {
      // Arrange
      final style = AppTheme.lightTheme.filledButtonTheme.style!;

      // Act
      final resting = style.backgroundColor!.resolve(const <WidgetState>{});
      final hovered = style.backgroundColor!.resolve(
        const <WidgetState>{WidgetState.hovered},
      );
      final disabled = style.backgroundColor!.resolve(
        const <WidgetState>{WidgetState.disabled},
      );

      // Assert
      // ADR-0010 rule 4: hover is a first-class state here, not an afterthought
      // inherited from a phone design.
      expect(resting, AppColors.primary);
      expect(hovered, isNot(resting));
      expect(disabled, AppColors.disabledSurface);
    });

    test('should give focused inputs a visibly thicker border, because the '
        'sales screen is driven by the keyboard', () {
      // Arrange
      final decoration = AppTheme.lightTheme.inputDecorationTheme;

      // Act
      final enabled = decoration.enabledBorder! as OutlineInputBorder;
      final focused = decoration.focusedBorder! as OutlineInputBorder;

      // Assert
      // The shopkeeper operates without a mouse. If focus is not obvious she does
      // not know where her typing is going.
      expect(focused.borderSide.color, AppColors.focus);
      expect(focused.borderSide.width, greaterThan(enabled.borderSide.width));
      // ADR-0037: focus is San Blas blue, never teja. Where the keyboard is
      // must not look like the call to action.
      expect(AppColors.focus, isNot(AppColors.primary));
    });

    test('ADR-0039: a field in error stays red while it has the focus, and '
        'its message wraps instead of being cut', () {
      // Arrange
      final decoration = AppTheme.lightTheme.inputDecorationTheme;

      // Act
      final error = decoration.errorBorder! as OutlineInputBorder;
      final focusedError = decoration.focusedErrorBorder! as OutlineInputBorder;

      // Assert — the keyboard lands on the first field in error, so its
      // focused border must still say "error", and thicker, like any focus.
      expect(focusedError.borderSide.color, AppColors.danger);
      expect(
        focusedError.borderSide.width,
        greaterThan(error.borderSide.width),
      );
      expect(decoration.errorStyle, AppTextStyles.error);
      expect(decoration.errorMaxLines, greaterThan(1));
    });

    test('ADR-0037: a switch that is on is San Blas blue, never teja', () {
      // Arrange
      final track = AppTheme.lightTheme.switchTheme.trackColor!;

      // Act
      final on = track.resolve({WidgetState.selected});
      final off = track.resolve(<WidgetState>{});

      // Assert
      expect(on, AppColors.focus);
      expect(off, AppColors.borderStrong);
    });

    test('ADR-0037: the text caret is focus blue, not the call-to-action teja',
        () {
      // Arrange
      final selection = AppTheme.lightTheme.textSelectionTheme;

      // Assert
      expect(selection.cursorColor, AppColors.focus);
      expect(selection.selectionColor, AppColors.selectedSurface);
    });

    test('ADR-0037: should paint the tocapu stripe under the top bar', () {
      // Arrange
      final shape = AppTheme.lightTheme.appBarTheme.shape!;

      // Act
      final dimensions = shape.dimensions.resolve(TextDirection.ltr);

      // Assert — the stripe takes the bar's bottom edge, the height the design
      // draws it at, and is the only decoration in the theme.
      expect(dimensions.bottom, AppSpacing.xs);
      expect(dimensions.top, 0);
      expect(AppColors.tocapuStripe, [
        AppColors.primary,
        AppColors.corn,
        AppColors.info,
        AppColors.background,
      ]);
    });
  });

  group('AppColors — ADR-0037 semantic rules', () {
    test('chilled is always San Blas blue and returnables always green', () {
      expect(AppColors.chilled, AppColors.info);
      expect(AppColors.chilledSurface, AppColors.infoSurface);
      expect(AppColors.returnable, AppColors.success);
      expect(AppColors.returnableSurface, AppColors.successSurface);
    });

    test('stock states map to warning and danger', () {
      expect(AppColors.stockLow, AppColors.warning);
      expect(AppColors.stockEmpty, AppColors.danger);
    });
  });

  group('AppTextStyles — ADR-0037 typography', () {
    test('every role uses the bundled Archivo family', () {
      for (final style in [
        AppTextStyles.pageTitle,
        AppTextStyles.body,
        AppTextStyles.price,
        AppTextStyles.button,
        AppTextStyles.input,
      ]) {
        expect(style.fontFamily, 'Archivo');
      }
    });

    test('every money and quantity style uses tabular figures, so amounts '
        'align on the decimal point', () {
      for (final style in [
        AppTextStyles.price,
        AppTextStyles.quantity,
      ]) {
        expect(style.fontFeatures, contains(const FontFeature.tabularFigures()));
      }
    });
  });

  group('AppSpacing', () {
    test('should expose the small values the scale is most often missing', () {
      // Arrange & Act & Assert
      // The reference project's violations clustered on `height: 2` and
      // `height: 6`, which its scale did not have. ADR-0010 rule 6 says the token
      // gets added; these two are here from the first commit.
      expect(AppSpacing.xxxs, 2);
      expect(AppSpacing.xs, 6);
    });

    test('should expose preconstructed const gaps, which is what makes the '
        'token win over a literal', () {
      // Arrange & Act
      const gap = AppSpacing.verticalLg;

      // Assert
      // `SizedBox(height: AppSpacing.lg)` is longer than `SizedBox(height: 16)`,
      // so the bare constant loses on convenience and therefore loses in practice.
      // This is the form that wins.
      expect(gap, isA<SizedBox>());
      expect((gap as SizedBox).height, AppSpacing.lg);
      expect(gap.width, isNull);
    });

    test('should expose ready-made insets for the shapes actually used', () {
      // Arrange & Act & Assert
      expect(AppSpacing.paddingLg, const EdgeInsets.all(AppSpacing.lg));
      expect(
        AppSpacing.horizontalPaddingMd,
        const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      );
    });
  });
}
