import 'package:licoreria_system/core/utils/search_query.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart_line.dart';

/// What the search field holds: a code or a name — BR-08.
///
/// A term made of digits only is a barcode and is looked up on Enter; anything
/// with a letter filters by name as she types. That distinction is core's
/// [SearchQuery], which the purchase shares; the quantity typed in front is the
/// sale's own.
abstract final class SaleQuery {
  static final RegExp _digits = RegExp(r'^\d+$');

  /// What reads as a number, sign included, so `-3*` and `0*` are taken as a
  /// quantity she typed, and refused, rather than as part of a name.
  static final RegExp _numberLike = RegExp(r'^[+-]?\d+$');

  /// The quantity separator: `6*7750182000123`.
  static const String separator = '*';

  /// The name to filter by, or `null` when [query] is empty or a code. A
  /// quantity typed as `6*` in front is not part of the name.
  static String? nameTerm(String query) {
    final star = query.indexOf(separator);
    return SearchQuery.nameTerm(
      star > 0 && isNumberLike(query.substring(0, star))
          ? query.substring(star + 1)
          : query,
    );
  }

  static bool isBarcode(String term) => SearchQuery.isBarcode(term);

  /// Whether [text] was meant as a number, valid or not.
  static bool isNumberLike(String text) => _numberLike.hasMatch(text.trim());

  /// [text] as a quantity: whole, from 1 to [CartLine.maxQuantity]. `null`
  /// for anything else — `0`, `-3`, `+3`, seven digits (PR #10 review, B2).
  static int? quantity(String text) {
    final trimmed = text.trim();
    if (!_digits.hasMatch(trimmed)) return null;
    final value = int.tryParse(trimmed);
    if (value == null || value < 1 || value > CartLine.maxQuantity) return null;
    return value;
  }

  /// The quantity typed as `6*` in front, or `null` when there is none or it
  /// is not one. The field shows it as "Cantidad: 6" before she adds anything.
  static int? explicitQuantity(String query) {
    final star = query.indexOf(separator);
    if (star <= 0) return null;
    return quantity(query.substring(0, star));
  }
}
