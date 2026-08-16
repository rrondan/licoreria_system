import 'package:flutter/widgets.dart';

/// The spacing scale, and the preconstructed widgets that make it win — ADR-0010,
/// rule 1.
///
/// This class is the whole argument of ADR-0010 in one file. The reference project
/// measured the same rule ("never hardcode") having opposite outcomes depending on
/// the API offered:
///
/// | Token | API offered | Violations across 316 files |
/// |---|---|---|
/// | Typography | ready-to-use named styles | **2** |
/// | Colour | constants only | **15** |
/// | Spacing | constants only | 47 `SizedBox` + 45 `EdgeInsets` |
///
/// `SizedBox(height: AppSpacing.lg)` is *longer* than `SizedBox(height: 16)`, so a
/// bare constant does not win on convenience and therefore does not get used.
/// [verticalLg] does win. That is why the const widgets and the ready-made
/// `EdgeInsets` below are not a convenience layer — they are the mechanism.
///
/// Rule 6: **if a value is missing, the token is added.** The absence of `2` and `6`
/// from the reference project's scale was a direct cause of its violations, which is
/// why both are present here from the first commit.
abstract final class AppSpacing {
  /// | Name | Value | Typical use |
  /// |---|---|---|
  /// | [xxxs] | 2 | Hairline gaps inside a chip or badge |
  /// | [xxs] | 4 | Between a label and its value |
  /// | [xs] | 6 | Dense list rows |
  /// | [sm] | 8 | Inside a control |
  /// | [md] | 12 | Between related controls |
  /// | [lg] | 16 | The default gutter |
  /// | [xl] | 24 | Between sections |
  /// | [xxl] | 32 | Around a page's content |
  /// | [xxxl] | 48 | Empty states, dialogs |
  static const double xxxs = 2;
  static const double xxs = 4;
  static const double xs = 6;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  // ------------------------------------------------------ Preconstructed gaps
  //
  // camelCase rather than the `verticalMD` the ADR sketches, because `CLAUDE.md`
  // fixes constants as `static const camelCase`. Same pattern, project spelling.

  static const Widget verticalXxxs = SizedBox(height: xxxs);
  static const Widget verticalXxs = SizedBox(height: xxs);
  static const Widget verticalXs = SizedBox(height: xs);
  static const Widget verticalSm = SizedBox(height: sm);
  static const Widget verticalMd = SizedBox(height: md);
  static const Widget verticalLg = SizedBox(height: lg);
  static const Widget verticalXl = SizedBox(height: xl);
  static const Widget verticalXxl = SizedBox(height: xxl);
  static const Widget verticalXxxl = SizedBox(height: xxxl);

  static const Widget horizontalXxxs = SizedBox(width: xxxs);
  static const Widget horizontalXxs = SizedBox(width: xxs);
  static const Widget horizontalXs = SizedBox(width: xs);
  static const Widget horizontalSm = SizedBox(width: sm);
  static const Widget horizontalMd = SizedBox(width: md);
  static const Widget horizontalLg = SizedBox(width: lg);
  static const Widget horizontalXl = SizedBox(width: xl);
  static const Widget horizontalXxl = SizedBox(width: xxl);

  // ------------------------------------------------------- Ready-made insets

  static const EdgeInsets paddingXs = EdgeInsets.all(xs);
  static const EdgeInsets paddingSm = EdgeInsets.all(sm);
  static const EdgeInsets paddingMd = EdgeInsets.all(md);
  static const EdgeInsets paddingLg = EdgeInsets.all(lg);
  static const EdgeInsets paddingXl = EdgeInsets.all(xl);

  static const EdgeInsets horizontalPaddingSm =
      EdgeInsets.symmetric(horizontal: sm);
  static const EdgeInsets horizontalPaddingMd =
      EdgeInsets.symmetric(horizontal: md);
  static const EdgeInsets horizontalPaddingLg =
      EdgeInsets.symmetric(horizontal: lg);

  static const EdgeInsets verticalPaddingSm =
      EdgeInsets.symmetric(vertical: sm);
  static const EdgeInsets verticalPaddingMd =
      EdgeInsets.symmetric(vertical: md);

  /// A dense list row: comfortable to read, cheap in vertical space. The catalog
  /// shows 50 to 70 products and the shopkeeper scans them with her eyes.
  static const EdgeInsets listRowPadding =
      EdgeInsets.symmetric(horizontal: lg, vertical: md);

  /// The gutter around a page's content.
  static const EdgeInsets pagePadding = EdgeInsets.all(xl);

  // ------------------------------------------------------------------ Radii

  static const double radiusSm = 4;
  static const double radiusMd = 8;
  static const double radiusLg = 12;

  static const BorderRadius borderRadiusSm =
      BorderRadius.all(Radius.circular(radiusSm));
  static const BorderRadius borderRadiusMd =
      BorderRadius.all(Radius.circular(radiusMd));
  static const BorderRadius borderRadiusLg =
      BorderRadius.all(Radius.circular(radiusLg));
}
