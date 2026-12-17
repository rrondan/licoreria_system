import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';

/// The checks of a stock exit (BR-62). Each returns `null` when the input is
/// fine.
abstract final class StockExitRules {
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
}
