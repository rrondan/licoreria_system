import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/table_mixins.dart';
import 'package:licoreria_system/features/purchases/domain/entities/supplier.dart';

/// Who supplies the merchandise — BR-127: the administrator registers and edits
/// them, no two not deleted share a name or a RUC, and a purchase may name one.
///
/// `ruc` is nullable because the store buys from suppliers who do not give one —
/// the seeded `Proveedor Sin RUC` exists to keep that path exercised.
@UseRowClass(Supplier, generateInsertable: true)
class SuppliersTable extends Table with AuditedTable {
  @override
  String get tableName => 'suppliers';

  TextColumn get name => text()();

  TextColumn get ruc => text().nullable()();

  TextColumn get phone => text().nullable()();

  TextColumn get notes => text().nullable()();
}
