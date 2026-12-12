import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/table_mixins.dart';
import 'package:licoreria_system/core/database/tables/suppliers_table.dart';
import 'package:licoreria_system/core/database/tables/users_table.dart';

/// Merchandise intake from a supplier — F5.
///
/// `document_type` shares the string `'boleta'` with `sales.issued_document`
/// deliberately (BR-41): it is one document seen from two tables that are read
/// together in the tax reports, and two spellings for the same thing is a bug
/// waiting in a `JOIN`.
class PurchasesTable extends Table with AuditedTable {
  @override
  String get tableName => 'purchases';

  /// Nullable: the store buys from people it does not record.
  TextColumn get supplierId =>
      text().nullable().references(SuppliersTable, #id)();

  IntColumn get occurredAt => integer()();

  TextColumn get documentType => text().nullable()();

  TextColumn get documentNumber => text().nullable()();

  /// Céntimos, the sum of the lines.
  IntColumn get total => integer()();

  TextColumn get notes => text().nullable()();

  /// Who recorded the purchase (BR-115). Added in v3 by rebuilding the table.
  TextColumn get userId => text().references(UsersTable, #id)();

  /// The administrator who typed her PIN so an assistant could record it (BR-115).
  /// Null when the administrator recorded it herself.
  TextColumn get authorizedByUserId =>
      text().nullable().references(UsersTable, #id)();

  @override
  List<String> get customConstraints => const [
    'CHECK (document_type IS NULL OR document_type IN '
        "('invoice', 'boleta', 'delivery_note', 'none'))",
  ];
}
