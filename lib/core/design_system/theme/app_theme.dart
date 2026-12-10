import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';

/// The single `ThemeData` — ADR-0010, rule 4.
///
/// Two things happen here and nowhere else. First, the tokens are mapped onto
/// Material 3's `ColorScheme`, so widgets that read `Theme.of(context)` land on the
/// same palette as widgets that read [AppColors] directly. Second, per-component
/// appearance is fixed centrally, including the `WidgetState` resolution for
/// **hover** — which on desktop is not an extra. There is a mouse, and the
/// shopkeeper sees hover feedback constantly.
///
/// The reference project's responsive machinery for three device classes is
/// dropped: the target is one Windows PC behind a counter. Adapting to window
/// resizing is a different problem and is handled by the layouts themselves.
///
/// Light theme only today. The night set is specified in ADR-0037 and built in a
/// later phase, as a second `ThemeData` over the same roles.
abstract final class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: _colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.surface,
      dividerColor: AppColors.divider,
      textTheme: _textTheme,
      appBarTheme: _appBarTheme,
      cardTheme: _cardTheme,
      dividerTheme: _dividerTheme,
      inputDecorationTheme: _inputDecorationTheme,
      // The caret is where the keyboard is, so it is blue like the focus border,
      // not teja like the button that commits (ADR-0037 semantic rule 3).
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.focus,
        selectionColor: AppColors.selectedSurface,
        selectionHandleColor: AppColors.focus,
      ),
      filledButtonTheme: _filledButtonTheme,
      outlinedButtonTheme: _outlinedButtonTheme,
      textButtonTheme: _textButtonTheme,
      listTileTheme: _listTileTheme,
      chipTheme: _chipTheme,
      switchTheme: _switchTheme,
      // The default splash is a phone idiom. On desktop the hover and focus
      // overlays below carry the feedback, and an ink ripple under a mouse
      // pointer reads as lag.
      splashFactory: NoSplash.splashFactory,
    );
  }

  static const ColorScheme _colorScheme = ColorScheme.light(
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    primaryContainer: AppColors.primaryLight,
    onPrimaryContainer: AppColors.primaryDark,
    secondary: AppColors.info,
    onSecondary: AppColors.n0,
    secondaryContainer: AppColors.infoSurface,
    onSecondaryContainer: AppColors.n800,
    error: AppColors.danger,
    onError: AppColors.n0,
    errorContainer: AppColors.dangerSurface,
    onErrorContainer: AppColors.n900,
    surface: AppColors.surface,
    onSurface: AppColors.textPrimary,
    surfaceContainerHighest: AppColors.surfaceMuted,
    onSurfaceVariant: AppColors.textSecondary,
    outline: AppColors.border,
    outlineVariant: AppColors.divider,
  );

  static const TextTheme _textTheme = TextTheme(
    headlineSmall: AppTextStyles.pageTitle,
    titleLarge: AppTextStyles.sectionTitle,
    titleMedium: AppTextStyles.cardTitle,
    bodyLarge: AppTextStyles.body,
    bodyMedium: AppTextStyles.body,
    bodySmall: AppTextStyles.bodySmall,
    labelLarge: AppTextStyles.button,
    labelMedium: AppTextStyles.label,
    labelSmall: AppTextStyles.caption,
  );

  static const AppBarTheme _appBarTheme = AppBarTheme(
    backgroundColor: AppColors.surface,
    foregroundColor: AppColors.textPrimary,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: false,
    titleTextStyle: AppTextStyles.pageTitle,
    // The identity's one decorative element, under the top bar (ADR-0037).
    shape: _TocapuStripeBorder(),
  );

  static const CardThemeData _cardTheme = CardThemeData(
    color: AppColors.surface,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(
      borderRadius: AppSpacing.borderRadiusMd,
      side: BorderSide(color: AppColors.border),
    ),
  );

  static const DividerThemeData _dividerTheme = DividerThemeData(
    color: AppColors.divider,
    thickness: 1,
    space: 1,
  );

  static const InputDecorationTheme _inputDecorationTheme =
      InputDecorationTheme(
    filled: true,
    fillColor: AppColors.surface,
    isDense: true,
    contentPadding: EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.md,
    ),
    hintStyle: AppTextStyles.inputHint,
    labelStyle: AppTextStyles.label,
    border: OutlineInputBorder(
      borderRadius: AppSpacing.borderRadiusMd,
      borderSide: BorderSide(color: AppColors.borderStrong),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: AppSpacing.borderRadiusMd,
      borderSide: BorderSide(color: AppColors.borderStrong),
    ),
    // Focus is San Blas blue, never teja: where the keyboard is must not look
    // like the call to action (ADR-0037).
    focusedBorder: OutlineInputBorder(
      borderRadius: AppSpacing.borderRadiusMd,
      borderSide: BorderSide(color: AppColors.focus, width: 2),
    ),
    // ADR-0039: a field's error is written under it, in the field's own
    // width. Three lines fit the longest message at the form column width.
    errorStyle: AppTextStyles.error,
    errorMaxLines: 3,
    errorBorder: OutlineInputBorder(
      borderRadius: AppSpacing.borderRadiusMd,
      borderSide: BorderSide(color: AppColors.danger),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: AppSpacing.borderRadiusMd,
      borderSide: BorderSide(color: AppColors.danger, width: 2),
    ),
    disabledBorder: OutlineInputBorder(
      borderRadius: AppSpacing.borderRadiusMd,
      borderSide: BorderSide(color: AppColors.n100),
    ),
  );

  static final FilledButtonThemeData _filledButtonTheme = FilledButtonThemeData(
    style: ButtonStyle(
      textStyle: const WidgetStatePropertyAll(AppTextStyles.button),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.md,
        ),
      ),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusMd),
      ),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return AppColors.disabledSurface;
        }
        if (states.contains(WidgetState.pressed)) return AppColors.primaryDark;
        if (states.contains(WidgetState.hovered)) return AppColors.primaryDark;
        return AppColors.primary;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return AppColors.textDisabled;
        }
        return AppColors.textOnPrimary;
      }),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
  );

  static final OutlinedButtonThemeData _outlinedButtonTheme =
      OutlinedButtonThemeData(
    style: ButtonStyle(
      textStyle: const WidgetStatePropertyAll(AppTextStyles.button),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.md,
        ),
      ),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusMd),
      ),
      side: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return const BorderSide(color: AppColors.n100);
        }
        if (states.contains(WidgetState.hovered)) {
          return const BorderSide(color: AppColors.focus);
        }
        return const BorderSide(color: AppColors.borderStrong);
      }),
      // The secondary action in the Cusco design: white, stone-coloured text.
      // Teja is reserved for the one primary action on screen.
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return AppColors.textDisabled;
        }
        return AppColors.textPrimary;
      }),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.hovered)) {
          return AppColors.surfaceMuted;
        }
        return AppColors.surface;
      }),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
  );

  static final TextButtonThemeData _textButtonTheme = TextButtonThemeData(
    style: ButtonStyle(
      textStyle: const WidgetStatePropertyAll(AppTextStyles.button),
      padding: const WidgetStatePropertyAll(AppSpacing.horizontalPaddingMd),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusSm),
      ),
      // Text-only actions are links in the Cusco design: San Blas blue.
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return AppColors.textDisabled;
        }
        if (states.contains(WidgetState.hovered)) return AppColors.linkHover;
        return AppColors.link;
      }),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.hovered)) return AppColors.hoverOverlay;
        return Colors.transparent;
      }),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
  );

  static const ListTileThemeData _listTileTheme = ListTileThemeData(
    contentPadding: AppSpacing.listRowPadding,
    titleTextStyle: AppTextStyles.bodyStrong,
    subtitleTextStyle: AppTextStyles.bodySmall,
    iconColor: AppColors.textSecondary,
    selectedTileColor: AppColors.selectedSurface,
    selectedColor: AppColors.textPrimary,
    shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusMd),
  );

  static const ChipThemeData _chipTheme = ChipThemeData(
    backgroundColor: AppColors.surface,
    side: BorderSide(color: AppColors.borderStrong),
    labelStyle: AppTextStyles.badge,
    padding: EdgeInsets.symmetric(
      horizontal: AppSpacing.sm,
      vertical: AppSpacing.xxs,
    ),
    shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusSm),
  );

  /// On is San Blas blue, off is the strong border: a toggle is a state, not
  /// the call to action, so it is never teja (ADR-0037 semantic rule 3). The
  /// thumb is white in both states, as the design draws it.
  static final SwitchThemeData _switchTheme = SwitchThemeData(
    thumbColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled)
          ? AppColors.disabledSurface
          : AppColors.surface,
    ),
    trackColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) {
        return AppColors.disabledSurface;
      }
      return states.contains(WidgetState.selected)
          ? AppColors.focus
          : AppColors.borderStrong;
    }),
    trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
  );
}

/// The tocapu stripe: teja, maíz, San Blas and cal, repeating along the bottom
/// edge of the top bar — the identity's only decorative element (ADR-0037).
///
/// Inspired by the geometric bands of Andean textiles, kept to one thin line
/// on purpose: no folklore motifs anywhere else. Painted by the bar's own
/// `Material` as its shape border, so every screen gets it from the theme and
/// no page lays it out.
class _TocapuStripeBorder extends ShapeBorder {
  const _TocapuStripeBorder();

  static const double _height = AppSpacing.xs;

  /// One width per colour in [AppColors.tocapuStripe]: wide, narrow, wide,
  /// narrow — the rhythm the design draws.
  static const List<double> _segmentWidths = [14, 6, 14, 6];

  @override
  EdgeInsetsGeometry get dimensions => const EdgeInsets.only(bottom: _height);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRect(
        Rect.fromLTRB(rect.left, rect.top, rect.right, rect.bottom - _height),
      );

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRect(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final top = rect.bottom - _height;
    final paint = Paint();
    var left = rect.left;
    var index = 0;
    while (left < rect.right) {
      final slot = index % AppColors.tocapuStripe.length;
      final right = left + _segmentWidths[slot];
      paint.color = AppColors.tocapuStripe[slot];
      canvas.drawRect(
        Rect.fromLTRB(left, top, right < rect.right ? right : rect.right, rect.bottom),
        paint,
      );
      left = right;
      index++;
    }
  }

  @override
  ShapeBorder scale(double t) => this;
}
