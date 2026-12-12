import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/customers/constants/customers_strings.dart';
import 'package:licoreria_system/features/customers/domain/usecases/customer_input_rules.dart';

/// The validators of the customers dialogs' fields (ADR-0039). Each returns
/// the message to write under the field, or `null` when it is fine.
///
/// They reuse the use cases' own rules, [CustomerInputRules], so a limit lives
/// in one place; the use cases check again, in case a caller skips the form.
abstract final class CustomerFieldValidators {
  static const String _context = 'CustomersForm';

  static String? name(String? text) =>
      _message(CustomerInputRules.name(text ?? '', context: _context));

  static String? note(String? text) =>
      _message(CustomerInputRules.note(text ?? '', context: _context));

  static String? reason(String? text) =>
      _message(CustomerInputRules.reason(text ?? '', context: _context));

  /// What was owed before (BR-84): more than zero.
  static String? amount(String? text) {
    final centimos = Money.parse(text ?? '');
    if (centimos == null) return CustomersStrings.amountInvalid;
    return _message(CustomerInputRules.positive(centimos, context: _context));
  }

  /// A payment: more than zero, and no more than [owed] (BR-83).
  static String? payment(String? text, {required int owed}) {
    final invalid = amount(text);
    if (invalid != null) return invalid;
    return Money.parse(text!)! > owed
        ? AppStrings.replace(CustomersStrings.paymentTooLarge, {
            'balance': Money.format(owed),
          })
        : null;
  }

  /// The limit of a tab: empty is none (BR-82).
  static String? creditLimit(String? text) {
    final trimmed = (text ?? '').trim();
    if (trimmed.isEmpty || Money.parse(trimmed) != null) return null;
    return CustomersStrings.amountInvalid;
  }

  static String? _message(AppError? error) => error?.message;
}
