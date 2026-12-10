import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';

/// The input checks every users use case shares: a name, a 4-digit PIN (BR-111)
/// and the shape of a recovery code (BR-116).
///
/// Returned as `AppError?` — `null` when the input is fine — so a use case can
/// chain them and return the first failure.
abstract final class UserInputRules {
  /// Every PIN is this long — BR-111. The pad, the dots, the fields and the
  /// forms all read it from here (PR #5 review S6).
  static const int pinLength = 4;

  static final RegExp _pin = RegExp('^\\d{$pinLength}\$');

  /// Letters and digits only, after [normalizeRecoveryCode].
  static final RegExp _recoveryCode = RegExp(r'^[A-Z0-9]{12}$');

  static AppError? name(String name, {required String context}) {
    if (name.trim().isNotEmpty) return null;
    return AppError.validation(
      message: UsersStrings.validationNameRequired,
      code: 'name',
      context: context,
    );
  }

  static AppError? pin(String pin, {required String context}) {
    if (_pin.hasMatch(pin)) return null;
    return AppError.validation(
      message: UsersStrings.validationPinFormat,
      code: 'BR-111',
      context: context,
    );
  }

  /// What she typed, as the code is stored: upper case, without the dashes or
  /// spaces she may have written it down with.
  static String normalizeRecoveryCode(String typed) =>
      typed.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

  static AppError? recoveryCode(String normalized, {required String context}) {
    if (_recoveryCode.hasMatch(normalized)) return null;
    return AppError.validation(
      message: UsersStrings.validationRecoveryCodeFormat,
      code: 'BR-116',
      context: context,
    );
  }
}
