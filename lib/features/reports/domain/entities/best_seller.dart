import 'package:freezed_annotation/freezed_annotation.dart';

part 'best_seller.freezed.dart';

/// What a product sold in a period, under the name of its latest sale in it.
@freezed
sealed class BestSeller with _$BestSeller {
  const factory BestSeller({
    required String productId,
    required String name,

    /// Base units.
    required int units,
    required int sold,
    required int? grossProfit,
  }) = _BestSeller;
}
