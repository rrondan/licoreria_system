import 'package:intl/intl.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';

/// Amounts held as `int` céntimos, written for the screen ([format]) and read
/// back from what she types ([parse]).
///
/// **Money is never a `double` in this system** — prohibition 3 of `CLAUDE.md`. A
/// sol is stored as 100, `S/ 4.50` as 450. This class is the only place the two
/// representations meet.
///
/// The division by 100 in [format] is the one place a `double` appears anywhere
/// near an amount, and it is contained: the value is consumed by the formatter on
/// the same line and is never stored, compared or arithmetic'd on.
///
/// **The symbol is placed by hand rather than by the locale.** `NumberFormat.
/// currency` puts it where CLDR says, which for Peruvian Spanish is *after* the
/// number. The receipt template writes `S/  87.00` with the symbol leading, and it
/// is the thing the customer reads, so the screen matches it rather than the other
/// way round.
abstract final class Money {
  static final NumberFormat _amount = NumberFormat(
    '#,##0.00',
    AppStrings.numberLocale,
  );

  static final NumberFormat _quantity = NumberFormat.decimalPattern(
    AppStrings.numberLocale,
  );

  /// Whole soles grouped by thousands as [format] writes them, `1,526.50`.
  static final RegExp _grouped = RegExp(
    r'^([1-9]\d{0,2}(?:,\d{3})+)(?:\.(\d{0,2}))?$',
  );

  /// Whole soles with no grouping, the decimals after a point or a comma.
  static final RegExp _plain = RegExp(r'^(\d*)(?:[.,](\d{0,2}))?$');

  /// Turns what she typed in an amount field into céntimos, or `null` if it is
  /// not a valid non-negative amount — BR-120.
  ///
  /// Accepts both `.` and `,` as the decimal separator: the numpad types `.`,
  /// but muscle memory from other apps sometimes types `,`, and rejecting the
  /// second is a paper cut with no upside at the counter. A comma before
  /// exactly three digits groups the thousands instead, as on the screen: until
  /// 2026-12-12 `1,526` was read as S/ 1.53 and `1,526.50` was refused. More
  /// than two decimals are refused, never rounded.
  static int? parse(String input) {
    final trimmed = input
        .trim()
        .replaceAll(AppStrings.currencySymbol, '')
        .trim();
    final match = _grouped.firstMatch(trimmed) ?? _plain.firstMatch(trimmed);
    if (match == null) return null;

    final whole = match[1]!.replaceAll(',', '');
    final decimals = match[2] ?? '';
    if (whole.isEmpty && decimals.isEmpty) return null;
    // The digits themselves, so no `double` is involved. `null` past 64 bits.
    final centimos = int.tryParse('$whole${decimals.padRight(2, '0')}');
    return centimos == null || centimos > maxCentimos ? null : centimos;
  }

  /// S/ 999,999.99 — the largest amount [parse] accepts.
  ///
  /// Not a business limit: nothing this store prices, sells in one go or
  /// counts in a drawer comes near it, so anything above is a typo (an extra
  /// row of zeros) rather than a real figure. It also keeps every parsed
  /// amount far inside the 64-bit integer range SQLite stores.
  static const int maxCentimos = 99999999;

  /// `450` becomes `S/ 4.50`.
  ///
  /// A negative amount reads `-S/ 12.50`, with the sign outside the symbol. Cash
  /// variances are recorded as they are and never corrected (BR-72), so a short
  /// drawer has to be able to say so.
  static String format(int centimos) {
    final sign = centimos < 0 ? '-' : '';
    return '$sign${AppStrings.currencySymbol} ${_amount.format(centimos.abs() / 100)}';
  }

  /// An amount written back into a field she can edit: two decimals, no symbol
  /// and **no grouping**, so she edits digits alone and [parse] reads it back as
  /// the same céntimos (PR #8 review, S1). Integer arithmetic, so no `double` is
  /// involved.
  static String formatForInput(int centimos) {
    final sign = centimos < 0 ? '-' : '';
    final value = centimos.abs();
    final cents = (value % 100).toString().padLeft(2, '0');
    return '$sign${value ~/ 100}.$cents';
  }

  /// Quantities are whole base units — prohibition 4 of `CLAUDE.md`. Grouped so a
  /// four-digit stock figure stays readable, and signed, because negative stock is
  /// information rather than an error to hide (BR-23).
  static String formatQuantity(int baseUnits) => _quantity.format(baseUnits);
}
