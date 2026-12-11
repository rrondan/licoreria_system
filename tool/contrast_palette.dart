// The day palette as tool/measure_contrast.dart measures it.
//
// Written out rather than imported from AppColors: AppColors imports Flutter,
// and the contrast tool has to run with plain `dart`. A copy can drift, so
// test/tool/contrast_palette_test.dart checks every value here against
// AppColors (PR #3 review S11). Change a token and that test fails until this
// file — and then ADR-0037's contrast tables — follow.

/// Each field is named after the `AppColors` token it copies, as `0xRRGGBB`.
abstract final class DayPalette {
  static const int background = 0xF6F2EA;
  static const int surface = 0xFFFFFF;
  static const int surfaceMuted = 0xFBF9F5;
  static const int textPrimary = 0x1E1F1C;
  static const int textSecondary = 0x55584F;
  static const int textMuted = 0x6A6C63;
  static const int borderStrong = 0x948B7A;
  static const int textDisabled = 0x948B7A;
  static const int primary = 0xA8471F;
  static const int primaryDark = 0x8C3A18;
  static const int primaryLight = 0xF7E7DF;
  static const int info = 0x1F4E8C;
  static const int linkHover = 0x163A6A;
  static const int infoSurface = 0xE3EEF8;
  static const int corn = 0xF6C453;
  static const int textOnPrimary = 0xFFFFFF;
  static const int success = 0x2F6B3F;
  static const int successSurface = 0xE5F0E6;
  static const int warning = 0x7A4F00;
  static const int warningSurface = 0xFDF1DF;
  static const int danger = 0x8A1C2B;
  static const int dangerSurface = 0xFBE9EA;

  // The shell's dark bar and the sale screen's dark blocks (2026-12-10).
  static const int n0 = 0xFFFFFF;
  static const int n100 = 0xEDE6DA;
  static const int n200 = 0xE4DDD0;
  static const int n900 = 0x1E1F1C;
  static const int textOnDark = 0xEDE6DA;
}
