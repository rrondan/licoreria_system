import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';

/// The checks every cash use case shares. Each returns `null` when the input is
/// fine, so a use case can return the first failure.
abstract final class CashInputRules {
  /// Who is doing it (BR-112). Every cash operation records a user, so nobody
  /// signed in is refused rather than recorded as no one.
  static ({String? userId, AppError? error}) signedInUser(
    CurrentUser currentUser, {
    required String context,
  }) {
    final user = currentUser.value;
    if (user != null) return (userId: user.id, error: null);
    return (
      userId: null,
      error: AppError.business(
        message: CashStrings.signInRequired,
        code: 'BR-112',
        context: context,
      ),
    );
  }

  /// An amount the drawer can hold: zero or more céntimos.
  static AppError? notNegative(int centimos, {required String context}) {
    if (centimos >= 0) return null;
    return AppError.validation(
      message: CashStrings.validationAmountInvalid,
      code: 'amount',
      context: context,
    );
  }

  /// A movement moves something: more than zero.
  static AppError? positive(int centimos, {required String context}) {
    if (centimos > 0) return null;
    return AppError.validation(
      message: CashStrings.validationAmountPositive,
      code: 'amount',
      context: context,
    );
  }

  /// BR-73: a withdrawal or a cash deposit says why.
  static AppError? reason(String reason, {required String context}) {
    if (reason.trim().isNotEmpty) return null;
    return AppError.validation(
      message: CashStrings.validationReasonRequired,
      code: 'BR-73',
      context: context,
    );
  }
}
