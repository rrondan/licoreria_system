import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/stock_exit_type.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/category_name_rule.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/product_name_rule.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/record_stocktake_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/stock_exit_rules.dart';

/// The validators of the catalog forms' fields (ADR-0039). Each returns the
/// message to write under the field, or `null` when it is fine.
///
/// Names and stock exits reuse the use cases' own rules, [ProductNameRule],
/// [CategoryNameRule] and [StockExitRules]. The rest guard what the use cases
/// receive already typed (an `int`, céntimos), so the check of what she typed
/// can only live here; `QuickAddBloc` calls these same validators, and the use
/// cases keep their invariant checks (`SaveProductUseCase`).
abstract final class CatalogFieldValidators {
  static const String _context = 'CatalogForm';

  /// A product or packaging name: not blank.
  static String? name(String? text) =>
      ProductNameRule.check(text ?? '', context: _context).error?.message;

  static String? categoryName(String? text) =>
      CategoryNameRule.check(text ?? '', context: _context).error?.message;

  /// BR-93: quick add needs a category.
  static String? category(String? categoryId) =>
      categoryId == null ? CatalogStrings.validationCategoryRequired : null;

  /// A price she must give.
  static String? price(String? text) => Money.parse(text ?? '') == null
      ? CatalogStrings.validationPriceInvalid
      : null;

  /// A packaging's price: required when the packaging is sold
  /// ([requiresPrice]), and valid whenever something is typed.
  static String? packagingPrice(String? text, {required bool requiresPrice}) {
    final typed = (text ?? '').trim();
    if (typed.isEmpty) {
      return requiresPrice
          ? CatalogStrings.validationPriceRequiredForSale
          : null;
    }
    return price(typed);
  }

  /// The chilled surcharge: optional, but valid when typed.
  static String? surcharge(String? text) {
    final typed = (text ?? '').trim();
    if (typed.isEmpty || Money.parse(typed) != null) return null;
    return CatalogStrings.validationSurchargeInvalid;
  }

  /// How many base units a packaging holds: a whole number, 1 or more.
  static String? factor(String? text) =>
      _wholeAtLeast(text, 1, CatalogStrings.validationFactorInvalid);

  /// The reorder level: a whole number of base units, 0 or more.
  static String? reorderLevel(String? text) =>
      _wholeAtLeast(text, 0, CatalogStrings.validationReorderLevelInvalid);

  /// How many returnables a packaging carries: a whole number, 1 or more.
  static String? returnableQuantity(String? text) => _wholeAtLeast(
    text,
    1,
    CatalogStrings.validationReturnableQuantityInvalid,
  );

  /// BR-65: the units counted, from 0 to the use case's limit.
  static String? countedUnits(String? text) {
    final typed = (text ?? '').trim();
    final value = _digits.hasMatch(typed) ? int.tryParse(typed) : null;
    return value == null || value > RecordStocktakeUseCase.maxCountedUnits
        ? CatalogStrings.validationCountInvalid
        : null;
  }

  /// BR-62: none is chosen when the dialog opens.
  static String? exitType(StockExitType? type) =>
      type == null ? CatalogStrings.validationExitTypeRequired : null;

  static String? exitUnits(String? text) {
    final typed = (text ?? '').trim();
    final value = _digits.hasMatch(typed) ? int.tryParse(typed) : null;
    if (value == null) return CatalogStrings.validationExitUnitsInvalid;
    return StockExitRules.units(value, context: _context)?.message;
  }

  static String? exitReason(String? text) =>
      StockExitRules.reason(text ?? '', context: _context)?.message;

  /// What was paid for an external withdrawal (BR-63): empty is nothing.
  static String? exitAmount(String? text) {
    final typed = (text ?? '').trim();
    if (typed.isEmpty) return null;
    final value = Money.parse(typed);
    if (value == null) return CatalogStrings.validationExitAmountInvalid;
    return StockExitRules.amount(value, context: _context)?.message;
  }

  /// Digits only: `int.tryParse` alone also reads `+3` and `0x10` (PR #8
  /// review, S4). The fields filter to digits as she types; this catches the
  /// rest.
  static final RegExp _digits = RegExp(r'^\d+$');

  static String? _wholeAtLeast(String? text, int minimum, String message) {
    final typed = (text ?? '').trim();
    if (!_digits.hasMatch(typed)) return message;
    final value = int.tryParse(typed);
    return value == null || value < minimum ? message : null;
  }
}
