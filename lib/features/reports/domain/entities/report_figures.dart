import 'package:freezed_annotation/freezed_annotation.dart';

part 'report_figures.freezed.dart';

/// The figures of a period, over its completed sales (BR-102). Amounts in
/// céntimos.
@freezed
sealed class ReportFigures with _$ReportFigures {
  const factory ReportFigures({
    /// The merchandise sold, deposits left out (BR-103).
    required int sold,
    required int salesCount,

    /// `null` with no line with a cost.
    required int? grossProfit,
    required int? marginPercent,
    required int soldWithoutCost,

    /// What the chilled surcharge added (BR-18).
    required int chilledRevenue,

    /// Deposits charged, never part of [sold] (BR-103).
    required int depositsCollected,
  }) = _ReportFigures;
}
