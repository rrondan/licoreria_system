import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/store/constants/store_strings.dart';

/// The checks the use case and the form share — BR-11, BR-121, BR-122. Each
/// returns `null` when the input is fine.
abstract final class StoreInputRules {
  static const int rucLength = 11;

  /// What each of the first ten digits weighs in the check digit.
  static const List<int> _rucWeights = [5, 4, 3, 2, 7, 6, 5, 4, 3, 2];

  static final RegExp _elevenDigits = RegExp('^\\d{$rucLength}\$');

  /// The cutoffs offered, in minutes since midnight: every whole hour from 2:00
  /// to 9:00 (BR-11).
  static final List<int> cutoffOptions = [
    for (var hour = 2; hour <= 9; hour++) hour * Duration.minutesPerHour,
  ];

  static AppError? tradeName(String text, {required String context}) =>
      _required(text, StoreStrings.tradeNameRequired, 'tradeName', context);

  static AppError? address(String text, {required String context}) =>
      _required(text, StoreStrings.addressRequired, 'address', context);

  /// BR-122: eleven digits, the last one checking the others.
  static AppError? ruc(String text, {required String context}) {
    final ruc = text.trim();
    if (!_elevenDigits.hasMatch(ruc)) {
      return _invalid(StoreStrings.rucLength, 'BR-122', context);
    }
    final digits = [for (final digit in ruc.split('')) int.parse(digit)];
    var sum = 0;
    for (final (index, weight) in _rucWeights.indexed) {
      sum += digits[index] * weight;
    }
    // 11 minus the remainder, and 10 and 11 count as 0 and 1.
    final expected = (11 - sum % 11) % 10;
    return digits.last == expected
        ? null
        : _invalid(StoreStrings.rucInvalid, 'BR-122', context);
  }

  static AppError? cutoff(int minutes, {required String context}) =>
      cutoffOptions.contains(minutes)
      ? null
      : _invalid(StoreStrings.cutoffInvalid, 'BR-11', context);

  /// An optional text as it is stored: `null` when blank.
  static String? optional(String? text) {
    final trimmed = text?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  static AppError? _required(
    String text,
    String message,
    String code,
    String context,
  ) => text.trim().isNotEmpty ? null : _invalid(message, code, context);

  static AppError _invalid(String message, String code, String context) =>
      AppError.validation(message: message, code: code, context: context);
}
