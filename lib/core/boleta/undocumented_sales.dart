import 'package:freezed_annotation/freezed_annotation.dart';

part 'undocumented_sales.freezed.dart';

/// The completed sales of a cash session with no Boleta of their own — BR-43,
/// decided 2026-12-11.
///
/// Those up to [threshold] go together on the day's consolidated Boleta. Those
/// over it called for one each: they are shown apart, never added to it.
/// Amounts are what was sold, in céntimos, deposits left out (BR-103).
@freezed
sealed class UndocumentedSales with _$UndocumentedSales {
  const factory UndocumentedSales({
    required int threshold,
    required int smallCount,
    required int smallAmount,
    required int largeCount,
    required int largeAmount,
  }) = _UndocumentedSales;

  const UndocumentedSales._();

  /// Adds up [amounts], one per undocumented sale.
  factory UndocumentedSales.of(
    Iterable<int> amounts, {
    required int threshold,
  }) {
    final small = amounts.where((amount) => amount <= threshold);
    final large = amounts.where((amount) => amount > threshold);
    int sum(Iterable<int> of) => of.fold(0, (total, amount) => total + amount);
    return UndocumentedSales(
      threshold: threshold,
      smallCount: small.length,
      smallAmount: sum(small),
      largeCount: large.length,
      largeAmount: sum(large),
    );
  }

  /// There is something to put on the day's consolidated Boleta.
  bool get callsForConsolidated => smallCount > 0;
}
