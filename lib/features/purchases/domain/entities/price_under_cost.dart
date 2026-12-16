import 'package:freezed_annotation/freezed_annotation.dart';

part 'price_under_cost.freezed.dart';

/// A packaging sold for less than it costs — BR-66.
@freezed
sealed class PriceUnderCost with _$PriceUnderCost {
  const factory PriceUnderCost({
    required String packagingName,

    /// Its ambient price, in céntimos.
    required int price,

    /// The cost per unit × its factor, in céntimos.
    required int cost,
  }) = _PriceUnderCost;
}
