import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/stock_exit_rules.dart';

void main() {
  const context = 'test';

  test('BR-62: units go from 1 to 99,999', () {
    for (final units in [1, 99999]) {
      expect(StockExitRules.units(units, context: context), isNull);
    }
    for (final units in [-1, 0, 100000]) {
      expect(
        StockExitRules.units(units, context: context),
        const AppError.validation(
          message: CatalogStrings.validationExitUnitsInvalid,
          code: 'BR-62',
          context: context,
        ),
        reason: '$units',
      );
    }
  });

  test('BR-62: the reason cannot be blank', () {
    expect(StockExitRules.reason('Se rompió', context: context), isNull);
    for (final reason in ['', '   ']) {
      expect(
        StockExitRules.reason(reason, context: context),
        const AppError.validation(
          message: CatalogStrings.validationExitReasonRequired,
          code: 'BR-62',
          context: context,
        ),
      );
    }
  });

  test('BR-63: what was paid is more than zero', () {
    expect(StockExitRules.amount(1, context: context), isNull);
    for (final amount in [0, -1]) {
      expect(
        StockExitRules.amount(amount, context: context),
        const AppError.validation(
          message: CatalogStrings.validationExitAmountZero,
          code: 'BR-63',
          context: context,
        ),
        reason: '$amount',
      );
    }
  });
}
