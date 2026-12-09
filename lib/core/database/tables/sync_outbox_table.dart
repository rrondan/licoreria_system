import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/table_mixins.dart';

/// Every syncable operation leaves a record here — ADR-0029.
///
/// **The table exists from v1**, so adding it later never means a migration
/// against a database already holding a real business's sales — the one category
/// of mistake this project treats as unrecoverable (ADR-0025). It does not stay
/// empty until Phase 6: Phase 1's catalog writes are the first to populate it, the
/// same transaction that inserts the business row (ADR-0029 rule 1). What is
/// deferred to Phase 6 is **draining** it — `SyncService` does not exist yet, so
/// rows accumulate here with nothing reading them until then.
///
/// The row is written **inside the same drift transaction** as the business
/// operation it describes. Not afterwards, not in a callback: a sale that commits
/// without its outbox entry is a sale that will never sync, and nothing downstream
/// would notice.
///
/// Local and ephemeral, so it takes both exceptions of `01-data-model.md`:
/// autoincrement, and `created_at` alone. `synced_at` is the second timestamp it
/// genuinely needs, and it says something an `updated_at` would not.
class SyncOutboxTable extends Table with EphemeralTable {
  @override
  String get tableName => 'sync_outbox';

  /// The table name the row belongs to.
  TextColumn get entity => text()();

  /// The UUID of the row — which exists locally and remotely as the same value,
  /// because ADR-0026 chose client-generated keys. That is what makes retrying a
  /// push a safe `upsert` rather than a duplicate.
  TextColumn get entityId => text()();

  TextColumn get operation => text()();

  /// JSON of the row.
  TextColumn get payload => text()();

  TextColumn get status => text().withDefault(const Constant('pending'))();

  IntColumn get attempts => integer().withDefault(const Constant(0))();

  TextColumn get lastError => text().nullable()();

  IntColumn get syncedAt => integer().nullable()();

  @override
  List<String> get customConstraints => const [
    "CHECK (operation IN ('insert', 'update', 'delete'))",
    "CHECK (status IN ('pending', 'sent', 'failed'))",
  ];
}
