import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/database/store_cutoff.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';

/// What the license needs from the database: when a business day starts
/// (BR-10). The license itself is in a file of its own (ADR-0043).
@lazySingleton
class LicenseLocalDataSource extends BaseLocalDataSource {
  const LicenseLocalDataSource(super.database);

  Future<int> cutoffMinutes() =>
      guard(database.readCutoffMinutes, context: 'cutoffMinutes');
}
