import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/features/store/domain/entities/nrus_category.dart';

part 'store.freezed.dart';

/// The store's own data — BR-121. There is one.
///
/// Not a `@UseRowClass` entity: the row also has `discount_enabled`, which no
/// screen sets (BR-26) and a save must leave as it is.
@freezed
sealed class Store with _$Store {
  const factory Store({
    required String tradeName,

    /// Eleven digits (BR-122).
    required String ruc,
    required String address,
    required String? phone,
    required NrusCategory nrusCategory,

    /// Minutes since midnight, as the column (BR-11).
    required int cutoffHour,
    required String? receiptFooter,
  }) = _Store;
}
