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
/// Light theme only, as `CLAUDE.md` fixes.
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
      filledButtonTheme: _filledButtonTheme,
      outlinedButtonTheme: _outlinedButtonTheme,
      textButtonTheme: _textButtonTheme,
      listTileTheme: _listTileTheme,
      chipTheme: _chipTheme,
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
    outlineVariant: AppColors.n100,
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
    shape: Border(bottom: BorderSide(color: AppColors.border)),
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
      borderSide: BorderSide(color: AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: AppSpacing.borderRadiusMd,
      borderSide: BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: AppSpacing.borderRadiusMd,
      borderSide: BorderSide(color: AppColors.primary, width: 2),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: AppSpacing.borderRadiusMd,
      borderSide: BorderSide(color: AppColors.danger),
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
          return const BorderSide(color: AppColors.primary);
        }
        return const BorderSide(color: AppColors.border);
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return AppColors.textDisabled;
        }
        return AppColors.primary;
      }),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.hovered)) {
          return AppColors.primaryLight;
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
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return AppColors.textDisabled;
        }
        return AppColors.primary;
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
    selectedTileColor: AppColors.primaryLight,
    selectedColor: AppColors.primaryDark,
    shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusMd),
  );

  static const ChipThemeData _chipTheme = ChipThemeData(
    backgroundColor: AppColors.surfaceMuted,
    side: BorderSide(color: AppColors.border),
    labelStyle: AppTextStyles.badge,
    padding: EdgeInsets.symmetric(
      horizontal: AppSpacing.sm,
      vertical: AppSpacing.xxs,
    ),
    shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusSm),
  );
}
