import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/utils/business_day.dart';

/// The one read of the store's cutoff (PR #13 review, suggestion 4): the cash
/// session, the receipt and the closing summary each had a copy, and a change
/// to one would have put the same sale on two business days.
extension StoreCutoff on AppDatabase {
  /// `store.cutoff_hour`, in minutes since midnight — ADR-0030. The default
  /// when no store has been set up yet.
  Future<int> readCutoffMinutes() async {
    final store = await select(storeTable).getSingleOrNull();
    return store?.cutoffHour ?? BusinessDay.defaultCutoffMinutes;
  }

  /// Whether the first-run setup has captured the store (BR-121).
  Future<bool> hasStore() async =>
      await select(storeTable).getSingleOrNull() != null;
}
