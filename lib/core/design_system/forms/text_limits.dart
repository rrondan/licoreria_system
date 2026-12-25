import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';

/// How much she can type in a free-text field — BR-119, decided 2026-12-10.
///
/// The field stops taking characters at the limit rather than refusing the
/// save, so there is no error to show. The counter appears only near the
/// limit ([counter]); a "3/60" under every field would be noise.
abstract final class TextLimits {
  /// A product, category, packaging or user name.
  static const int name = 60;

  /// The reason of a cash movement, the note of a close.
  static const int reason = 200;

  /// A customer's phone or the store's, with room for a country code and
  /// spaces.
  static const int phone = 20;

  /// The store's address: two lines of the receipt, and some room.
  static const int address = 100;

  /// The store's own text at the end of the receipt.
  static const int receiptFooter = 200;

  /// A barcode as scanned or typed. GTIN-14 is the longest standard one; the
  /// rest is room for a store's own codes.
  static const int barcode = 32;

  /// A license as pasted (BR-128): about 200 characters, with room for the
  /// blanks of a message.
  static const int license = 1000;

  /// The number of a supplier's document on a purchase: a series and a
  /// correlative, such as `F001-00012345`, with room to spare.
  static const int documentNumber = 20;

  /// The most digits a whole-number field takes (a factor, a reorder level, a
  /// quantity): up to 999,999. Not a business limit, a guard against a held
  /// key, the same as `Money.maxCentimos` for amounts (BR-119; PR #8 review,
  /// S4).
  static const int _wholeNumberDigits = 6;

  /// The `inputFormatters` of a whole-number field: digits only, so `+3`,
  /// `-3` and `0x10` cannot be typed, and at most [_wholeNumberDigits].
  static final List<TextInputFormatter> wholeNumber = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(_wholeNumberDigits),
  ];

  /// The most digits a count of empties takes: up to 999,999,999,999.
  ///
  /// More than [wholeNumber]'s six because what it is checked against can
  /// pass 999,999: the empties the lines of a purchase carry are packs × the
  /// returnables one pack carries, as many as 999,999 crates × 12 bottles. Not
  /// a business limit either: a guard against a held key (BR-119).
  static const int _returnableCountDigits = 12;

  /// The `inputFormatters` of the count of empties handed to the supplier:
  /// digits only, at most [_returnableCountDigits].
  static final List<TextInputFormatter> returnableCount = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(_returnableCountDigits),
  ];

  /// From this share of the limit on, the counter shows.
  static const double _counterFrom = 0.8;

  /// The `buildCounter` of every limited field: nothing until she is close
  /// to the limit, then "55/60".
  static Widget? counter(
    BuildContext context, {
    required int currentLength,
    required bool isFocused,
    required int? maxLength,
  }) {
    if (maxLength == null || currentLength < maxLength * _counterFrom) {
      return null;
    }
    return Text(
      AppStrings.replace(AppStrings.characterCount, {
        'current': '$currentLength',
        'max': '$maxLength',
      }),
      style: AppTextStyles.caption,
    );
  }
}
