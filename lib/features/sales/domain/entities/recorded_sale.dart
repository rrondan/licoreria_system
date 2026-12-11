import 'package:freezed_annotation/freezed_annotation.dart';

part 'recorded_sale.freezed.dart';

/// What recording a sale returns: enough to tell her it is done and to print
/// it later. The full aggregate stays in the database (ADR-0023: aggregates are
/// mapped explicitly, and nothing here needs the rows).
@freezed
sealed class RecordedSale with _$RecordedSale {
  const factory RecordedSale({
    required String id,

    /// Global and never reused (BR-25).
    required int receiptNumber,
    required int total,
    required int occurredAt,
  }) = _RecordedSale;
}
