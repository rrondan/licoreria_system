import 'package:intl/intl.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';

/// Formatting for amounts held as `int` céntimos.
///
/// **Money is never a `double` in this system** — prohibition 3 of `CLAUDE.md`. A
/// sol is stored as 100, `S/ 4.50` as 450. This class is the only place the two
/// representations meet, and it converts in one direction only: céntimos in,
/// display string out. There is deliberately no parser here, because turning typed
/// input into céntimos is a Phase 1 concern and needs validation rules that do not
/// exist yet.
///
/// The division by 100 below is the one place a `double` appears anywhere near an
/// amount, and it is contained: the value is consumed by the formatter on the same
/// line and is never stored, compared or arithmetic'd on.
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

  /// Turns what she typed in a price field into céntimos, or `null` if it is
  /// not a valid non-negative amount — the Phase 1 concern the class doc
  /// above flagged before there was a form to need it.
  ///
  /// Accepts both `.` and `,` as the decimal separator: the numpad types `.`,
  /// but muscle memory from other apps sometimes types `,`, and rejecting the
  /// second is a paper cut with no upside at the counter.
  ///
  /// A `double` appears here too, exactly as it does in [format]: contained to
  /// the one line that needs it, never stored or compared. `.round()` rather
  /// than truncation absorbs the float imprecision `4.10 * 100` can produce
  /// (`409.99999999994`), which truncating would silently turn into `409`.
  static int? parse(String input) {
    final trimmed = input
        .trim()
        .replaceAll(AppStrings.currencySymbol, '')
        .trim();
    if (trimmed.isEmpty) return null;

    final value = double.tryParse(trimmed.replaceAll(',', '.'));
    // `double.tryParse` also accepts `NaN`, `Infinity` and `1e300`; `.round()`
    // then throws inside the BLoC handler and the form shows no error at all
    // (PR #1 review, 2026-12-08). Rejected here like any other non-amount.
    if (value == null || !value.isFinite || value < 0) return null;

    final centimos = (value * 100).round();
    return centimos > maxCentimos ? null : centimos;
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
  /// and **no grouping**, so [parse] reads it back as the same céntimos.
  ///
  /// Until 2026-12-10 the packaging dialog filled its fields with a grouped
  /// `1,250.00`, which [parse] reads as `1.250.00` and refuses: a packaging of
  /// S/ 1,000 or more could not be saved untouched (PR #8 review, S1). Integer
  /// arithmetic, so no `double` is involved.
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
