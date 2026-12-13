import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/features/store/domain/entities/nrus_category.dart';
import 'package:licoreria_system/features/store/domain/entities/store.dart';

part 'store_settings.freezed.dart';

/// What the "Datos de la tienda" form needs to open.
@freezed
sealed class StoreSettings with _$StoreSettings {
  const factory StoreSettings({
    /// `null` until the first-run setup captures it.
    required Store? store,

    /// The cutoff in force, the default one while there is no store.
    required int cutoffHour,

    /// No cash session was ever opened (BR-11).
    required bool canChangeCutoff,

    /// Each category's monthly threshold, in céntimos (BR-50, BR-53).
    required int category1Limit,
    required int category2Limit,
  }) = _StoreSettings;

  const StoreSettings._();

  int limitOf(NrusCategory category) => switch (category) {
    NrusCategory.category1 => category1Limit,
    NrusCategory.category2 => category2Limit,
  };
}
