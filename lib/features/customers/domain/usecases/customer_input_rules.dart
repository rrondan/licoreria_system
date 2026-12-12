import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/customers/constants/customers_strings.dart';

/// The checks the customers use cases and their forms share. Each returns
/// `null` when the input is fine.
abstract final class CustomerInputRules {
  /// Who is doing it (BR-112): nobody signed in is refused rather than
  /// recorded as no one.
  static ({String? userId, AppError? error}) signedInUser(
    CurrentUser currentUser, {
    required String context,
  }) {
    final user = currentUser.value;
    if (user != null) return (userId: user.id, error: null);
    return (
      userId: null,
      error: AppError.business(
        message: CustomersStrings.signInRequired,
        code: 'BR-112',
        context: context,
      ),
    );
  }

  static AppError? name(String name, {required String context}) =>
      _required(name, CustomersStrings.nameRequired, 'name', context);

  /// BR-84: what was owed before says where it comes from.
  static AppError? note(String note, {required String context}) =>
      _required(note, CustomersStrings.noteRequired, 'BR-84', context);

  /// BR-83: a void says why.
  static AppError? reason(String reason, {required String context}) =>
      _required(reason, CustomersStrings.reasonRequired, 'BR-83', context);

  /// A movement moves something: more than zero céntimos.
  static AppError? positive(int centimos, {required String context}) =>
      centimos > 0
      ? null
      : AppError.validation(
          message: CustomersStrings.amountPositive,
          code: 'amount',
          context: context,
        );

  static AppError? _required(
    String text,
    String message,
    String code,
    String context,
  ) => text.trim().isNotEmpty
      ? null
      : AppError.validation(message: message, code: code, context: context);

  /// An optional text as it is stored: `null` when blank.
  static String? optional(String text) {
    final trimmed = text.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
