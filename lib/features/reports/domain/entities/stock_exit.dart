import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/core/inventory/stock_exit_type.dart';

part 'stock_exit.freezed.dart';

/// Merchandise that left without a sale (BR-104).
@freezed
sealed class StockExit with _$StockExit {
  const factory StockExit({
    required String id,

    /// By the clock.
    required DateTime occurredAt,
    required StockExitType type,

    /// The product's name today: the movement keeps none.
    required String productName,

    /// Base units that left, above 0.
    required int units,

    /// What they cost when they left, `null` if it was not known yet (BR-61).
    required int? cost,
    required String reason,
  }) = _StockExit;
}
