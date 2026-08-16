import 'package:flutter/material.dart';

/// The only source of colour in the application — ADR-0010, rule 3.
///
/// The rule that matters here is not "centralize colours", which everybody agrees
/// with. It is **no colour may be used without being declared first**. The reference
/// project had 15 hardcoded colours, two of which duplicated tokens that already
/// existed, and two more that were *in use across five files and declared nowhere* —
/// debt invisible to any design inventory.
///
/// If a new value is needed, it is added here first and used second. There is no
/// local exception.
///
/// Light theme only. Nothing here assumes a dark counterpart, and adding one later
/// means adding a second set of tokens rather than walking the UI.
abstract final class AppColors {
  // ------------------------------------------------------------------ Neutrals
  //
  // The N-scale is the backbone: surfaces, borders, text. Ten steps is more than a
  // POS needs today, and that is deliberate — the reference project's violations
  // clustered where the scale ran out.

  static const Color n0 = Color(0xFFFFFFFF);
  static const Color n50 = Color(0xFFF7F8FA);
  static const Color n100 = Color(0xFFEDEFF3);
  static const Color n200 = Color(0xFFDDE1E8);
  static const Color n300 = Color(0xFFC3C9D4);
  static const Color n400 = Color(0xFF9AA2B1);
  static const Color n500 = Color(0xFF6E7787);
  static const Color n600 = Color(0xFF515A69);
  static const Color n700 = Color(0xFF3A424F);
  static const Color n800 = Color(0xFF262D38);
  static const Color n900 = Color(0xFF151A22);

  // --------------------------------------------------------------------- Brand

  static const Color primary = Color(0xFF1F5F8B);
  static const Color primaryDark = Color(0xFF16455F);
  static const Color primaryLight = Color(0xFFE3EFF7);
  static const Color onPrimary = n0;

  // ------------------------------------------------------------------ Feedback
  //
  // Four states, each with a surface tint for the persistent, actionable notices
  // that `AppError.hardware` and `AppError.business` require (ADR-0020, rule 7).

  static const Color success = Color(0xFF2E7D4F);
  static const Color successSurface = Color(0xFFE6F4EC);
  static const Color warning = Color(0xFFB26A00);
  static const Color warningSurface = Color(0xFFFDF1DF);
  static const Color danger = Color(0xFFC0392B);
  static const Color dangerSurface = Color(0xFFFBEAE8);
  static const Color info = Color(0xFF2A6F97);
  static const Color infoSurface = Color(0xFFE7F1F7);

  // ------------------------------------------------------------------ Surfaces

  static const Color background = n50;
  static const Color surface = n0;
  static const Color surfaceMuted = n100;
  static const Color border = n200;
  static const Color divider = n200;

  // ----------------------------------------------------------------- Text roles

  static const Color textPrimary = n900;
  static const Color textSecondary = n600;
  static const Color textMuted = n500;
  static const Color textDisabled = n400;
  static const Color textOnPrimary = n0;

  // -------------------------------------------------------- Interaction states
  //
  // Hover is a first-class state on desktop (ADR-0010, rule 4): there is a mouse,
  // and the shopkeeper sees these constantly.

  static const Color hoverOverlay = Color(0x0F1F5F8B);
  static const Color focusOverlay = Color(0x1F1F5F8B);
  static const Color pressedOverlay = Color(0x291F5F8B);
  static const Color disabledSurface = n100;

  // ------------------------------------------------------------ Domain statuses
  //
  // Declared here rather than resolved in a widget, because ADR-0023 rule 3 keeps
  // Flutter types out of entities: a product's stock state is a domain fact, and
  // the colour that expresses it is a presentation one.

  /// Stock at or below the reorder level (BR-64).
  static const Color stockLow = warning;

  /// Stock at zero or negative. Negative stock is information, not an error to
  /// hide (BR-23), so it is highlighted rather than suppressed.
  static const Color stockEmpty = danger;

  /// Stock comfortably above the reorder level.
  static const Color stockHealthy = success;

  /// An inactive product: hidden from the POS, kept in history.
  static const Color inactive = n400;
}
