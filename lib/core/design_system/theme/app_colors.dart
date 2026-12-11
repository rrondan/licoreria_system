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
/// **The values are the Cusco palette of ADR-0037**: the materials of the city —
/// whitewash (*cal*), Inca stone at night (*piedra noche*), andesite, roof tile
/// (*teja*), the blue of the San Blas doors, and corn (*maíz*). The token *names*
/// are ADR-0010's and did not change; ADR-0037 maps old values to new. Every text
/// pair is measured at WCAG AA in that ADR.
///
/// Three semantic rules come with the palette, and they are why some tokens below
/// are aliases rather than values:
/// - **chilled is always San Blas blue** ([chilled]);
/// - **returnables are always green** ([returnable]);
/// - **stock states** are warning, danger, and solid danger for negative stock,
///   which is shown, never hidden (BR-23).
///
/// Light theme only for now. ADR-0037 defines the night set and schedules it for
/// a later phase; it is a second set of these same roles, not new ones.
abstract final class AppColors {
  // ------------------------------------------------------------------ Neutrals
  //
  // The N-scale is the backbone: surfaces, borders, text. Warm, from cal (n50)
  // to piedra noche (n900). Steps without a value in the design are derived
  // between their neighbours and measured in ADR-0037.

  static const Color n0 = Color(0xFFFFFFFF);

  /// Cal — the whitewash of Cusco's walls. The page background.
  static const Color n50 = Color(0xFFF6F2EA);

  /// Row separators.
  static const Color n100 = Color(0xFFEDE6DA);
  static const Color n200 = Color(0xFFE4DDD0);

  /// The lightest neutral that still bounds a control: 3.37:1 on white, 3.02:1
  /// on cal (WCAG 1.4.11). Darkened from the design's `#D3CABA` (1.62:1) by the
  /// owner's decision on PR #3. `n300` and `n700` had no consumer and were
  /// removed (ADR-0034).
  static const Color n400 = Color(0xFF948B7A);

  /// The lightest neutral that still reads as text on cal: 4.78:1.
  static const Color n500 = Color(0xFF6A6C63);

  /// Andesita — the grey of the stone. Secondary text, 6.5:1 on cal.
  static const Color n600 = Color(0xFF55584F);
  static const Color n800 = Color(0xFF2A2B27);

  /// Piedra noche — Inca stone at night. Primary text, 14.8:1 on cal.
  static const Color n900 = Color(0xFF1E1F1C);

  // --------------------------------------------------------------------- Brand

  /// Teja — roof tile. The primary call to action. White on it: 5.86:1.
  static const Color primary = Color(0xFFA8471F);

  /// Teja, hovered or pressed. White on it: 7.68:1.
  static const Color primaryDark = Color(0xFF8C3A18);

  /// A teja tint under teja text: 4.87:1. Derived, not in the design.
  static const Color primaryLight = Color(0xFFF7E7DF);
  static const Color onPrimary = n0;

  /// Maíz — corn. Keys on dark bars and the "Heredado" badge; only ever under
  /// or beside dark text, never as text on a light surface (1.6:1).
  static const Color corn = Color(0xFFF6C453);

  // ------------------------------------------------------------------ Feedback
  //
  // Four states, each with a surface tint for the persistent, actionable notices
  // that `AppError.hardware` and `AppError.business` require (ADR-0020, rule 7).

  static const Color success = Color(0xFF2F6B3F);
  static const Color successSurface = Color(0xFFE5F0E6);
  static const Color warning = Color(0xFF7A4F00);
  static const Color warningSurface = Color(0xFFFDF1DF);
  static const Color danger = Color(0xFF8A1C2B);
  static const Color dangerSurface = Color(0xFFFBE9EA);

  /// Text on a solid [danger] fill: 9.2:1.
  static const Color onDanger = n0;

  /// Azul San Blas — the blue of the doors in the San Blas quarter.
  static const Color info = Color(0xFF1F4E8C);
  static const Color infoSurface = Color(0xFFE3EEF8);

  // ------------------------------------------------------------------ Surfaces

  static const Color background = n50;
  static const Color surface = n0;

  /// A panel raised off a white surface, such as the totals block.
  static const Color surfaceMuted = Color(0xFFFBF9F5);
  static const Color border = n200;

  /// Input outlines, secondary buttons, chips and the off switch: anything
  /// whose edge says "this is a control" must pass 3:1 (WCAG 1.4.11).
  static const Color borderStrong = n400;
  static const Color divider = n100;

  // ----------------------------------------------------------------- Text roles

  static const Color textPrimary = n900;
  static const Color textSecondary = n600;
  static const Color textMuted = n500;

  /// Exempt from contrast minimums (WCAG 1.4.3, inactive components).
  static const Color textDisabled = n400;
  static const Color textOnPrimary = n0;

  // -------------------------------------------------------- Interaction states
  //
  // Hover is a first-class state on desktop (ADR-0010, rule 4): there is a mouse,
  // and the shopkeeper sees these constantly. Focus and links are San Blas blue,
  // so the keyboard's position is never confused with the call to action.

  static const Color focus = info;
  static const Color link = info;

  /// 11.4:1 on white.
  static const Color linkHover = Color(0xFF163A6A);
  static const Color selectedSurface = infoSurface;
  static const Color hoverOverlay = Color(0x0F1F4E8C);
  static const Color disabledSurface = n100;

  // ------------------------------------------------------------ Domain statuses
  //
  // Declared here rather than resolved in a widget, because ADR-0023 rule 3 keeps
  // Flutter types out of entities: a product's stock state is a domain fact, and
  // the colour that expresses it is a presentation one.

  /// Chilled (*helada*) is **always** San Blas blue — ADR-0037.
  static const Color chilled = info;

  /// The fill of a chilled pill, under [chilled] text: 7.07:1.
  static const Color chilledSurface = infoSurface;

  /// Returnables (*envases*) are **always** green — ADR-0037.
  static const Color returnable = success;

  /// The fill of a returnable pill, under [returnable] text: 5.44:1.
  static const Color returnableSurface = successSurface;

  /// The packaging a product sells by default: a solid ink pill, the strongest
  /// neutral mark in the catalog, because it is structural rather than a state.
  static const Color defaultBadge = n900;

  /// Text on [defaultBadge]: cal on ink, 14.83:1.
  static const Color onDefaultBadge = n50;

  /// The lit filter chip above a table: the same ink fill as [defaultBadge],
  /// because both say "this one" (ADR-0038). Text on it: [onFilterSelected].
  static const Color filterSelected = n900;
  static const Color onFilterSelected = n50;

  /// A value carried over from the previous product in bulk load rather than
  /// typed for this one (2026-08-16 decision). Dark text on corn: 10.2:1.
  static const Color inheritedBadge = corn;

  /// Stock at or below the reorder level (BR-64).
  static const Color stockLow = warning;

  /// Stock at zero or negative. Negative stock is information, not an error to
  /// hide (BR-23): at zero it is danger text, below zero a solid danger badge.
  static const Color stockEmpty = danger;

  /// An inactive product: hidden from the POS, kept in history. Was `n400`,
  /// 2.57:1 on white — under AA for the label it colours; fixed by ADR-0037.
  static const Color inactive = n600;

  // ------------------------------------------------------- Sales screen (2026-12-10)
  //
  // Proposed with the sales screen redesign: one new value ([scrim]) and one
  // alias ([textOnDark]). The rest of the redesign reuses the tokens above.

  /// Labels on the dark total and change blocks: n100 on n900, 13.35:1.
  static const Color textOnDark = n100;

  /// The backdrop under a dialog: n900 at 48 %. Never carries text.
  static const Color scrim = Color(0x7A1E1F1C);

  // ---------------------------------------------------------------- Decoration

  /// The tocapu stripe under the top bar — the identity's **only** decorative
  /// element (ADR-0037). Teja, maíz, San Blas, cal, repeating.
  static const List<Color> tocapuStripe = [primary, corn, info, n50];
}
