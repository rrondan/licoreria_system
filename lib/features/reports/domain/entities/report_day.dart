import 'package:freezed_annotation/freezed_annotation.dart';

part 'report_day.freezed.dart';

/// One business day of a week or a month.
@freezed
sealed class ReportDay with _$ReportDay {
  const factory ReportDay({
    required DateTime day,
    required int salesCount,
    required int sold,
    required int? grossProfit,
  }) = _ReportDay;
}
