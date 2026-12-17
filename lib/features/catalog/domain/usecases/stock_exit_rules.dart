import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/record_stocktake_usecase.dart';

/// The checks of a stock exit (BR-62, BR-63), shared by the form and the use
/// case. Each returns `null` when the input is fine.
abstract final class StockExitRules {
  /// Something leaves: from 1 unit to the most one count takes.
  static AppError? units(int units, {required String context}) {
    if (units >= 1 && units <= RecordStocktakeUseCase.maxCountedUnits) {
      return null;
    }
    return AppError.validation(
      message: CatalogStrings.validationExitUnitsInvalid,
      code: 'BR-62',
      context: context,
    );
  }

  /// BR-62: every exit says why. INV-19's `CHECK` refuses only a `NULL`, so a
  /// blank one is refused here.
  static AppError? reason(String reason, {required String context}) {
    if (reason.trim().isNotEmpty) return null;
    return AppError.validation(
      message: CatalogStrings.validationExitReasonRequired,
      code: 'BR-62',
      context: context,
    );
  }

  /// What was paid, in céntimos: more than zero. Nothing paid is no amount.
  static AppError? amount(int centimos, {required String context}) {
    if (centimos > 0) return null;
    return AppError.validation(
      message: CatalogStrings.validationExitAmountZero,
      code: 'BR-63',
      context: context,
    );
  }
}
