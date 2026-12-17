import 'package:freezed_annotation/freezed_annotation.dart';

part 'supplier.freezed.dart';

/// Who sells the store its merchandise — glossary "Supplier", BR-127. Also the
/// row of `suppliers` (ADR-0023).
@freezed
sealed class Supplier with _$Supplier {
  const factory Supplier({
    required String id,
    required String name,

    /// Checked by BR-122 when one is typed; `null` for a supplier who gives
    /// none.
    required String? ruc,
    required String? phone,
    required String? notes,
    required int createdAt,
    required int updatedAt,
    required int? deletedAt,
  }) = _Supplier;
}
