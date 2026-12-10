import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';

/// A category's name, as both creating and renaming accept it: trimmed, and
/// not blank. A blank name used to reach the database as-is (PR #1 review).
abstract final class CategoryNameRule {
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
        message: CatalogStrings.categoryValidationNameRequired,
        code: 'name',
        context: context,
      ),
    );
  }
}
