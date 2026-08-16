import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/table_mixins.dart';

/// Who supplies the merchandise.
///
/// Purely descriptive: it is the one table in the schema with no `BR-XX` of its own
/// (debt D3 in `docs/plan/status.md`). That may be correct for a table that only
/// records names, and it is noted rather than fixed in case the missing rule shows
/// up while building Phase 4.
///
/// `ruc` is nullable because the store buys from suppliers who do not give one —
/// the seeded `Proveedor Sin RUC` exists to keep that path exercised.
class SuppliersTable extends Table with AuditedTable {
  @override
  String get tableName => 'suppliers';

  TextColumn get name => text()();

  TextColumn get ruc => text().nullable()();

  TextColumn get phone => text().nullable()();

  TextColumn get notes => text().nullable()();
}
