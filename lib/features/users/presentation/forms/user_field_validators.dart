import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/usecases/user_input_rules.dart';

/// The validators of the users forms' fields (ADR-0039). Each returns the
/// message to write under the field, or `null` when it is fine.
///
/// They reuse the use cases' own rules, [UserInputRules], so the PIN length
/// and the recovery code's shape live in one place; the use cases check again.
abstract final class UserFieldValidators {
  static const String _context = 'UserForm';

  static String? name(String? text) =>
      UserInputRules.name(text ?? '', context: _context)?.message;

  /// BR-111: four digits.
  static String? pin(String? text) =>
      UserInputRules.pin(text ?? '', context: _context)?.message;

  /// The PIN typed again. Only a typo is checked here; the shape is the first
  /// field's job, so a short PIN is not reported twice.
  static String? Function(String?) confirmationOf(String Function() pin) =>
      (text) =>
          (text ?? '') == pin() ? null : UsersStrings.validationPinMismatch;

  /// BR-116: twelve letters and digits, with or without the dashes.
  static String? recoveryCode(String? text) => UserInputRules.recoveryCode(
    UserInputRules.normalizeRecoveryCode(text ?? ''),
    context: _context,
  )?.message;
}
