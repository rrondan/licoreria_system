import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/store/domain/entities/store.dart';
import 'package:licoreria_system/features/store/domain/entities/store_settings.dart';

/// The store's data — BR-121.
abstract interface class StoreRepository {
  Stream<StoreSettings> watchSettings();

  /// Writes the store, the first time or correcting it. Refused when it moves
  /// the cutoff after the first cash session (BR-11).
  ///
  /// [isFirstRun] says nobody is signed in. It is refused once there is a user:
  /// from then on it takes the administrator (BR-110).
  Future<Result<void, AppError>> saveStore(
    Store store, {
    required bool isFirstRun,
  });
}
