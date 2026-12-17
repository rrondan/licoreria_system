import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';

/// What a RUC is — BR-122: eleven digits, the last one checking the others.
///
/// In `core/` because two features take a RUC: the store's data, and a
/// supplier's (BR-127).
abstract final class RucRules {
  /// Every RUC is this long. The forms' formatters read it from here.
  static const int length = 11;

  /// What each of the first ten digits weighs in the check digit.
  static const List<int> _weights = [5, 4, 3, 2, 7, 6, 5, 4, 3, 2];

  static final RegExp _elevenDigits = RegExp('^\\d{$length}\$');

  /// BR-122: `null` when [text], trimmed, is eleven digits whose last one
  /// checks the others.
  static AppError? ruc(String text, {required String context}) {
    final ruc = text.trim();
    if (!_elevenDigits.hasMatch(ruc)) {
      return _invalid(AppStrings.rucLength, context);
    }
    final digits = [for (final digit in ruc.split('')) int.parse(digit)];
    var sum = 0;
    for (final (index, weight) in _weights.indexed) {
      sum += digits[index] * weight;
    }
    // 11 minus the remainder, and 10 and 11 count as 0 and 1.
    final expected = (11 - sum % 11) % 10;
    return digits.last == expected
        ? null
        : _invalid(AppStrings.rucInvalid, context);
  }

  static AppError _invalid(String message, String context) =>
      AppError.validation(message: message, code: 'BR-122', context: context);
}
