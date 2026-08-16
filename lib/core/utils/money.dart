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

  /// `450` becomes `S/ 4.50`.
  ///
  /// A negative amount reads `-S/ 12.50`, with the sign outside the symbol. Cash
  /// variances are recorded as they are and never corrected (BR-72), so a short
  /// drawer has to be able to say so.
  static String format(int centimos) {
    final sign = centimos < 0 ? '-' : '';
    return '$sign${AppStrings.currencySymbol} ${_amount.format(centimos.abs() / 100)}';
  }

  /// The same amount without the symbol, for columns that carry it in the header.
  /// Always two decimals, so a column of prices aligns on the point.
  static String formatBare(int centimos) => _amount.format(centimos / 100);

  /// Quantities are whole base units — prohibition 4 of `CLAUDE.md`. Grouped so a
  /// four-digit stock figure stays readable, and signed, because negative stock is
  /// information rather than an error to hide (BR-23).
  static String formatQuantity(int baseUnits) => _quantity.format(baseUnits);
}
