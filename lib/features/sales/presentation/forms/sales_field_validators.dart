import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';

/// Per-field checks of the sales dialogs (ADR-0039). Each returns the
/// message shown under its field, or `null`.
abstract final class SalesFieldValidators {
  /// Cash received: empty means the exact amount; otherwise at least [total].
  static String? received(String? text, {required int total}) {
    final trimmed = (text ?? '').trim();
    if (trimmed.isEmpty) return null;
    final centimos = Money.parse(trimmed);
    if (centimos == null) return SalesStrings.amountInvalid;
    if (centimos < total) return SalesStrings.receivedTooLow;
    return null;
  }

  /// One part of a mixed payment: empty is nothing paid that way.
  static String? part(String? text) {
    final trimmed = (text ?? '').trim();
    if (trimmed.isEmpty) return null;
    return Money.parse(trimmed) == null ? SalesStrings.amountInvalid : null;
  }

  /// A line's quantity: a whole number, at least 1.
  static String? quantity(String? text) {
    final value = int.tryParse((text ?? '').trim());
    return value == null || value < 1 ? SalesStrings.quantityInvalid : null;
  }

  /// Empties handed over for one returnable: 0 up to what the line carries
  /// (BR-33).
  static String? exchanged(String? text, {required int carried}) {
    final value = int.tryParse((text ?? '').trim());
    if (value == null || value < 0) return SalesStrings.quantityInvalid;
    return value > carried ? SalesStrings.exchangeTooMany : null;
  }

  /// The reason of a void: required (INV-13).
  static String? voidReason(String? text) =>
      (text ?? '').trim().isEmpty ? SalesStrings.voidReasonRequired : null;

  /// What a field holds as céntimos, `0` when empty. Call after validating.
  static int amountOf(String text) => Money.parse(text.trim()) ?? 0;
}
