/// The column sets every table shares — `docs/domain/01-data-model.md`,
/// "Conventions that apply to every table".
///
/// These live one directory above `tables/` on purpose: that directory carries a
/// scoped `analysis_options.yaml` silencing `recursive_getters` for drift's column
/// idiom, and the rule attached to it is that nothing but `Table` subclasses goes
/// in. A mixin is not a subclass, and none of the columns below use `check()`, so
/// neither the exception nor its blast radius has to grow.
library;

import 'package:drift/drift.dart';
import 'package:licoreria_system/core/utils/id_generator.dart';

/// The audit trio, plus the UUID v7 primary key of ADR-0026.
///
/// Applied to every table that is **not** local and ephemeral. The criterion is in
/// `01-data-model.md` under the audit exception: a table whose rows are *consumed*
/// rather than edited, and which does not sync, carries only `createdAt`. Everything
/// else carries all three.
///
/// Timestamps are `INTEGER` epoch milliseconds in UTC. Conversion to local time
/// happens in `presentation/`, and grouping happens by **business day** rather than
/// by calendar date (ADR-0030) — a raw-date `GROUP BY` is a defect, not a shortcut.
mixin AuditedTable on Table {
  /// Client-generated so a row has its identity before it reaches SQLite.
  TextColumn get id => text().clientDefault(IdGenerator.newId)();

  IntColumn get createdAt => integer()();

  IntColumn get updatedAt => integer()();

  /// Logical deletion. **No business query reads rows with a non-null
  /// `deletedAt`**, and every partial unique index in this schema carries
  /// `deleted_at IS NULL` for the same reason.
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// A local, ephemeral table: `print_queue` and `sync_outbox`, and only those two.
///
/// Autoincrement is allowed here (ADR-0026) because these rows never travel as
/// entities, and `createdAt` alone is allowed because a queued receipt is printed
/// and finished with. `status` and `attempts` already carry the state that an
/// `updatedAt` would duplicate, and neither table is ever soft-deleted.
mixin EphemeralTable on Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get createdAt => integer()();
}
