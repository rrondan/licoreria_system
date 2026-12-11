import 'package:freezed_annotation/freezed_annotation.dart';

part 'sale_line.freezed.dart';

/// One line of a recorded sale, as its snapshot in `sale_lines` has it
/// (BR-100): the names, the price and the surcharge of the moment it was sold,
/// never the catalog's today.
@freezed
sealed class SaleLine with _$SaleLine {
  const factory SaleLine({
    required String productName,
    required String packagingName,
    required int packagingQuantity,

    /// Céntimos per packaging, without the surcharge.
    required int unitPrice,

    /// Céntimos per packaging; 0 when sold at room temperature (BR-16).
    required int appliedChilledSurcharge,
    required int subtotal,

    /// A deposit line (BR-32), not merchandise.
    required bool isReturnableLine,
  }) = _SaleLine;
}
