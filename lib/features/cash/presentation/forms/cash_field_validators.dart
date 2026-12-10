import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/domain/usecases/cash_input_rules.dart';

/// The validators of the cash dialogs' fields (ADR-0039). Each returns the
/// message to write under the field, or `null` when it is fine.
///
/// They reuse the use cases' own rules, [CashInputRules], so a limit lives in
/// one place; the use cases check again, in case a caller skips the form.
abstract final class CashFieldValidators {
  static const String _context = 'CashForm';

  /// An amount that moves money: the opening float (BR-70), a withdrawal or a
  /// cash deposit. More than zero.
  static String? positiveAmount(String? text) {
    final centimos = Money.parse(text ?? '');
    if (centimos == null) return CashStrings.validationAmountInvalid;
    return CashInputRules.positive(centimos, context: _context)?.message;
  }

  /// The count at close (BR-78). Zero is a count: the drawer may be empty.
  static String? countedAmount(String? text) {
    final centimos = Money.parse(text ?? '');
    if (centimos == null) return CashStrings.validationAmountInvalid;
    return CashInputRules.notNegative(centimos, context: _context)?.message;
  }

  /// BR-73: a withdrawal or a cash deposit says why.
  static String? reason(String? text) =>
      CashInputRules.reason(text ?? '', context: _context)?.message;
}
