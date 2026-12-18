import 'package:freezed_annotation/freezed_annotation.dart';

part 'handed_returnable.freezed.dart';

/// One row of "Envases entregados al proveedor": a returnable type the lines
/// of a purchase carry, and how many empties of it she handed to the supplier
/// — BR-32, BR-33.
///
/// The purchase passes every row the screen showed, those at 0 included. The
/// transaction works out again which returnables the lines carry and how many,
/// and refuses the purchase when that is not exactly these rows (BR-06): a
/// link changed meanwhile.
@freezed
sealed class HandedReturnable with _$HandedReturnable {
  const factory HandedReturnable({
    required String returnableProductId,

    /// What the lines carried, as the screen showed it under "Llegaron": the
    /// sum of packs × quantity over the lines (BR-31).
    required int carried,

    /// The empties handed, from 0 to [carried] (BR-33).
    required int count,
  }) = _HandedReturnable;
}
