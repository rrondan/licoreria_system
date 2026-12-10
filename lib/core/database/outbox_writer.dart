import 'dart:convert';

import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/utils/clock.dart';

/// Writes one `sync_outbox` row — ADR-0029.
///
/// **Call it inside the business operation's transaction.** Drift runs every
/// query made on the same [AppDatabase] inside `transaction(...)` as part of
/// that transaction, so a row written here commits or rolls back with the
/// change it describes. Called outside one, it is a write of its own, which is
/// exactly the window ADR-0029 exists to close.
///
/// A service rather than a method on `BaseLocalDataSource`: ADR-0009 keeps that
/// class to error mapping and transactions, so it cannot become a catch-all.
/// Until 2026-12-10 the cash, catalog and users datasources each had their own
/// copy, and the copies already differed in signature and in where the time
/// came from (D11, PR #6 review S8).
@lazySingleton
class OutboxWriter {
  const OutboxWriter(this._database, this._clock);

  final AppDatabase _database;
  final Clock _clock;

  /// Records that [entity] row [entityId] had [operation] (`insert`, `update`)
  /// done to it, with [payload] as the JSON a remote copy will need.
  Future<void> write({
    required String entity,
    required String entityId,
    required String operation,
    required Map<String, Object?> payload,
  }) => _database
      .into(_database.syncOutboxTable)
      .insert(
        SyncOutboxTableCompanion.insert(
          entity: entity,
          entityId: entityId,
          operation: operation,
          payload: jsonEncode(payload),
          createdAt: _clock.now().millisecondsSinceEpoch,
        ),
      );
}
