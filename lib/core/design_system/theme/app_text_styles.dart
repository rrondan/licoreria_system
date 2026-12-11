import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';

/// Typography, named by role — ADR-0010, rule 2.
///
/// This is the token that worked in the reference project: **2 violations across 316
/// files**, against colour's 15 and spacing's 92. The reason is stated in ADR-0010
/// and is worth repeating here, because it is the design brief for this file: the
/// typography token won because it **covered every real case**. Nobody had to invent
/// a style, so nobody did.
///
/// Rule 2's obligation follows from that: a style that is missing gets **added
/// here**, never written inline. The moment one `TextStyle(` appears in a widget,
/// this file has stopped being the authority and the count starts climbing.
///
/// **Archivo**, bundled as assets (ADR-0037): the app is offline-first and never
/// fetches a font. Sizes and weights follow the Cusco design; ADR-0037 maps each
/// size it uses onto these roles. The sale screen's two big figures, the total and
/// the change, share `figureXL` (48; the 2026-12-10 amendment to ADR-0037
/// replaced the 44 and 64 it first specified).
abstract final class AppTextStyles {
  static const String _fontFamily = 'Archivo';

  // --------------------------------------------------------------- Structure

  /// A page's title. One per screen.
  static const TextStyle pageTitle = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 26,
    fontWeight: FontWeight.w800,
    height: 1.2,
    color: AppColors.textPrimary,
  );

  /// "LICORERÍA" at the left of the shell's dark bar (ADR-0013). n0 on n900,
  /// 16.56:1.
  static const TextStyle brand = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 17,
    fontWeight: FontWeight.w800,
    height: 1.2,
    letterSpacing: 0.55,
    color: AppColors.n0,
  );

  /// A tab of the shell's bar, inactive: n100 on n900, 13.35:1. The active
  /// one is n0 and w700.
  static const TextStyle tab = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.2,
    color: AppColors.textOnDark,
  );

  /// A section heading inside a page.
  static const TextStyle sectionTitle = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w800,
    height: 1.25,
    color: AppColors.textPrimary,
  );

  /// A card or panel heading.
  static const TextStyle cardTitle = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.4,
    color: AppColors.textPrimary,
  );

  // -------------------------------------------------------------------- Body

  static const TextStyle body = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: AppColors.textPrimary,
  );

  /// Body text carrying emphasis — a product name in a list, for instance.
  static const TextStyle bodyStrong = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.45,
    color: AppColors.textPrimary,
  );

  static const TextStyle bodySecondary = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: AppColors.textSecondary,
  );

  static const TextStyle bodySmall = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: AppColors.textSecondary,
  );

  /// A validation or persistence failure inline in a form — rule 6: the
  /// value was missing, so it is added here rather than written inline as
  /// `TextStyle(color: Theme.of(context).colorScheme.error)`, which is not
  /// this file and reads the platform's error colour instead of
  /// [AppColors.danger].
  static const TextStyle error = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: AppColors.danger,
  );

  // ------------------------------------------------------------ Small print

  /// A field label above its control.
  static const TextStyle label = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.35,
    color: AppColors.textSecondary,
  );

  /// Supporting text: a hint, a count, a unit.
  static const TextStyle caption = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.35,
    color: AppColors.textMuted,
  );

  /// Text inside a chip or badge.
  static const TextStyle badge = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    height: 1.2,
    color: AppColors.textSecondary,
  );

  /// A table's column header. Written in capitals by the caller's string, not
  /// by a text transform, so a screen reader reads the word rather than the
  /// letters; the tracking is what tells it apart from a badge (ADR-0038).
  static const TextStyle columnHeader = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: 0.55,
    color: AppColors.textSecondary,
  );

  // ------------------------------------------------------------------ Money
  //
  // Amounts get their own roles and are tabular on purpose: a column of prices
  // that does not align on the decimal point is harder to scan, and scanning a
  // price list is most of what the catalog screen is for.

  static const List<FontFeature> _tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  /// A price in a list row.
  static const TextStyle price = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.textPrimary,
    fontFeatures: _tabularFigures,
  );

  /// A packaging's price in the catalog's detail pane: the figure she came to
  /// check, so it outweighs the name beside it (17/800 in the design).
  static const TextStyle priceLarge = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 17,
    fontWeight: FontWeight.w800,
    height: 1.25,
    color: AppColors.textPrimary,
    fontFeatures: _tabularFigures,
  );

  /// A quantity or a stock figure.
  static const TextStyle quantity = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.textPrimary,
    fontFeatures: _tabularFigures,
  );

  /// The one figure a stat tile exists to show: stock, stock minimum
  /// (24/800 in the design).
  /// A digit on the PIN pad.
  static const TextStyle pinKey = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.2,
    color: AppColors.textPrimary,
    fontFeatures: _tabularFigures,
  );

  /// The recovery code, shown once to be copied onto paper (BR-116). Wide
  /// letter spacing so each character is read on its own.
  static const TextStyle recoveryCode = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    height: 1.2,
    letterSpacing: 3,
    color: AppColors.textPrimary,
    fontFeatures: _tabularFigures,
  );

  static const TextStyle statFigure = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w800,
    height: 1.2,
    color: AppColors.textPrimary,
    fontFeatures: _tabularFigures,
  );

  /// The figure read from across the counter: the total to charge and the
  /// change, on the sales screen (2026-12-10 redesign). The largest figure in
  /// the app; white on n900, 16.56:1.
  static const TextStyle figureXL = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 48,
    fontWeight: FontWeight.w800,
    height: 1.1,
    color: AppColors.textPrimary,
    fontFeatures: _tabularFigures,
  );

  /// The sale's total inside checkout, beside its title.
  static const TextStyle saleTotal = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 36,
    fontWeight: FontWeight.w800,
    height: 1.1,
    color: AppColors.textPrimary,
    fontFeatures: _tabularFigures,
  );

  // ----------------------------------------------------------------- Controls

  static const TextStyle button = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  static const TextStyle input = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.4,
    color: AppColors.textPrimary,
  );

  static const TextStyle inputHint = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.4,
    color: AppColors.textMuted,
  );
}
