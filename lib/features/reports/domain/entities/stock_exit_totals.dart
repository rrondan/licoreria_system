import 'package:freezed_annotation/freezed_annotation.dart';

part 'stock_exit_totals.freezed.dart';

/// What the stock exits of a period cost, by type, and what was paid for them.
/// An exit with no known cost adds nothing.
@freezed
sealed class StockExitTotals with _$StockExitTotals {
  const factory StockExitTotals({
    required int shrinkageCost,
    required int ownUseCost,
    required int externalWithdrawalCost,

    /// Cash received for the external withdrawals (BR-63).
    required int cashReceived,
  }) = _StockExitTotals;
}
