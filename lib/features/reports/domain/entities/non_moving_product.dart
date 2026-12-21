import 'package:freezed_annotation/freezed_annotation.dart';

part 'non_moving_product.freezed.dart';

/// A product on the shelf with no sale in the last 30 business days.
@freezed
sealed class NonMovingProduct with _$NonMovingProduct {
  const factory NonMovingProduct({
    required String productId,
    required String name,

    /// Base units; negative is possible (BR-23).
    required int stock,

    /// The business day of its last completed sale, `null` if it never sold.
    required DateTime? lastSaleDay,
  }) = _NonMovingProduct;
}
