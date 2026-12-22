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

  static const EdgeInsets horizontalPaddingXs = EdgeInsets.symmetric(
    horizontal: xs,
  );
  static const EdgeInsets horizontalPaddingSm = EdgeInsets.symmetric(
    horizontal: sm,
  );
  static const EdgeInsets horizontalPaddingMd = EdgeInsets.symmetric(
    horizontal: md,
  );
  static const EdgeInsets horizontalPaddingLg = EdgeInsets.symmetric(
    horizontal: lg,
  );

  static const EdgeInsets verticalPaddingSm = EdgeInsets.symmetric(
    vertical: sm,
  );
  static const EdgeInsets verticalPaddingMd = EdgeInsets.symmetric(
    vertical: md,
  );

  /// A dense list row: comfortable to read, cheap in vertical space. The catalog
  /// shows 50 to 70 products and the shopkeeper scans them with her eyes.
  static const EdgeInsets listRowPadding = EdgeInsets.symmetric(
    horizontal: lg,
    vertical: md,
  );

  /// The gutter around a page's content.
  static const EdgeInsets pagePadding = EdgeInsets.all(xl);

  /// A table cell: the design's 14 px gutter rounds to [md].
  static const EdgeInsets cellPadding = EdgeInsets.symmetric(horizontal: md);

  // ----------------------------------------------------------------- Layout
  //
  // The store's PC runs at **1366×768** (owner, 2026-12-09), and these widths
  // are the design canvas's at that size (ADR-0038). They are maxima and fixed
  // panes, never percentages: on a larger monitor the content keeps its shape
  // and the extra room stays empty, rather than stretching a name field across
  // 2,500 px.

  /// The detail pane beside a list: the catalog's selected product, bulk
  /// load's session list.
  static const double detailPaneWidth = 400;

  /// The product form's left column (name, category, switches).
  static const double formColumnWidth = 360;

  /// The quick-add panel, and the help aside next to it.
  static const double quickAddPanelWidth = 680;
  static const double quickAddAsideWidth = 300;

  /// A single-column page that edits a short list: categories.
  static const double narrowPageWidth = 760;

  /// One row of a dense table. Twelve fit on a 768 px screen under the bar.
  static const double tableRowHeight = 40;

  /// The fixed numeric columns of a table: stock, price, factor. Wide enough
  /// for "PRECIO UND" on one line and "S/ 1,250.00" in the cell.
  static const double numericColumnWidth = 112;

  /// A figure's column in a report: "-S/ 999,999.99" and "Nunca se
  /// vendió" read whole.
  static const double reportColumnWidth = 160;

  /// Who did something, in a report beside a reason: a longer name ends in
  /// "…".
  static const double reportNameWidth = 200;

  /// The status column: wide enough for "Stock negativo" as a pill.
  static const double statusColumnWidth = 132;

  /// A short figure: a packaging's factor.
  static const double compactColumnWidth = 80;

  /// An EAN-13 at body size, with its cell padding.
  static const double barcodeColumnWidth = 140;

  /// A clickable row's trailing chevron, with its cell padding.
  static const double chevronColumnWidth = 48;

  /// A row of a short list she edits in place, such as the categories: room
  /// for a drag handle and a button, or for the inline rename field.
  static const double listItemHeight = 60;

  /// A table row that holds buttons, such as the product form's packagings:
  /// taller than [tableRowHeight] so a button fits with room around it.
  static const double formRowHeight = 48;

  /// The sign-in, first-administrator and recovery panels: one centred column,
  /// narrow enough to read as a single card on a 1366 px screen.
  static const double credentialPanelWidth = 440;

  /// A key of the PIN pad. Large enough to hit with a thumb on a touch screen
  /// and with a mouse without aiming.
  static const double pinKeySize = 72;

  /// One of the four dots that show how many digits have been typed.
  static const double pinDotSize = 16;

  // ------------------------------------------------- Shell (ADR-0013, 2026-12-10)

  /// The dark bar every signed-in screen sits under, and each tab in it.
  static const double tabBarHeight = 56;

  /// The corn line under the active tab.
  static const double tabIndicatorHeight = 4;

  /// The tocapu stripe under the bar: the identity's one decoration
  /// (ADR-0037).
  static const double tocapuStripeHeight = 6;

  /// The sales screen's right-hand panel: the total, the deposits and the
  /// checkout button, beside the cart. What is left of 1366 px goes to the
  /// cart.
  static const double saleSummaryWidth = 360;

  // ------------------------------------------- Sales screen (2026-12-10 redesign)

  /// Checkout, and the dark change block inside it.
  static const double checkoutDialogWidth = 760;
  static const double changePanelWidth = 300;

  /// The empties dialog (F4).
  static const double exchangeDialogWidth = 600;

  /// The receipts not printed yet (2026-12-11).
  static const double printQueueDialogWidth = 480;

  /// A label column beside a field or a count: the mixed payment's methods,
  /// "trae 8 de 12", a result's stock.
  static const double labelColumnWidth = 96;

  /// The returnable's name in a cart line's empties block.
  static const double returnableNameWidth = 196;

  /// One empty, filled or ringed (returnablePip).
  static const double pipSize = 12;

  /// The bar at the left edge of the selected line, and the outline around it.
  static const double selectionBarWidth = 4;
  static const double selectionOutlineWidth = 2;

  /// A key drawn on screen (keycap), and a chip or badge in a row.
  static const double keyCapHeight = 20;
  static const double chipHeight = 24;

  /// The cart's column header, and the bar over the name results.
  static const double columnHeaderHeight = 36;
  static const double resultsHeaderHeight = 32;

  /// The number field between − and + in the empties dialog.
  static const double stepperFieldWidth = 80;

  // ---------------------------------------------------------- Purchase screen

  /// A purchase line's packaging picker: "Caja x24 (24 u.)" in full.
  static const double purchasePackagingWidth = 220;

  /// Its packs, up to 999,999, with "Escribe cuántos empaques llegaron." read
  /// whole under it within the theme's three lines. The error gets this width
  /// less 32 of padding: at 120 it took four lines and was cut.
  static const double purchasePacksWidth = 160;

  /// Its cost per pack, up to "999,999.99".
  static const double purchaseCostWidth = 160;

  /// The purchase's supplier picker: "Distribuidora Demo SAC · RUC
  /// 20000000001" with room to spare; a longer name ends in "…".
  static const double purchaseSupplierWidth = 400;

  /// The rows of the empties handed to the supplier, once there are more than
  /// three: three of them, each a count field of 44 and [sm] above and below,
  /// and the rest scroll. Three or fewer are read whole, the warnings under
  /// them included. Past it the lines would lose their room at 1366×768
  /// (ADR-0038).
  static const double handedRowsMaxHeight = 180;

  // ------------------------------------------------------------------ Radii

  static const double radiusSm = 4;
  static const double radiusMd = 8;
  static const double radiusLg = 12;

  static const BorderRadius borderRadiusSm = BorderRadius.all(
    Radius.circular(radiusSm),
  );
  static const BorderRadius borderRadiusMd = BorderRadius.all(
    Radius.circular(radiusMd),
  );
  static const BorderRadius borderRadiusLg = BorderRadius.all(
    Radius.circular(radiusLg),
  );
}
