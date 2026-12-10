import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';

/// A product's name, and a packaging's, as saving accepts them: trimmed, and
/// not blank. Written once and read by `SaveProductUseCase` and by the forms'
/// validators (ADR-0039, decision 8; PR #8 review, S10).
abstract final class ProductNameRule {
  /// The trimmed name, or the error to return.
  static ({String? name, AppError? error}) check(
    String typed, {
    required String context,
  }) {
    final name = typed.trim();
    if (name.isNotEmpty) return (name: name, error: null);
    return (
      name: null,
      error: AppError.validation(
        message: CatalogStrings.validationNameRequired,
        code: 'name',
        context: context,
      ),
    );
  }
}
