import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/ruc/ruc_rules.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';

/// The checks the supplier dialog and the save use case share — BR-127,
/// BR-122. Each returns `null` when the input is fine.
abstract final class SupplierInputRules {
  static AppError? name(String text, {required String context}) =>
      text.trim().isNotEmpty
      ? null
      : AppError.validation(
          message: PurchasesStrings.supplierNameRequired,
          code: 'name',
          context: context,
        );

  /// BR-122 when one is typed: a supplier may give no RUC.
  static AppError? ruc(String text, {required String context}) =>
      text.trim().isEmpty ? null : RucRules.ruc(text, context: context);

  /// An optional text as it is stored: `null` when blank.
  static String? optional(String text) {
    final trimmed = text.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
