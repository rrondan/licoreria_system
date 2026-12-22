import 'package:freezed_annotation/freezed_annotation.dart';

part 'report_hour.freezed.dart';

/// What sold in one hour of the clock, over all the days of a period.
@freezed
sealed class ReportHour with _$ReportHour {
  const factory ReportHour({
    /// 0 to 23.
    required int hour,
    required int salesCount,

    /// Deposits left out (BR-103).
    required int sold,
  }) = _ReportHour;
}
