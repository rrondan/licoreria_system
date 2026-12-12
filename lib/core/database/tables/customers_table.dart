import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/table_mixins.dart';
import 'package:licoreria_system/features/customers/domain/entities/customer.dart';

/// A customer, recorded **only when needed**.
///
/// An ordinary counter sale is anonymous and creates nobody. A customer exists for
/// one of two reasons: a tab, which has no anonymous form (BR-80), or an ID number
/// on a Boleta above the S/700 threshold (BR-42).
@UseRowClass(Customer, generateInsertable: true)
class CustomersTable extends Table with AuditedTable {
  @override
  String get tableName => 'customers';

  TextColumn get name => text()();

  /// National ID.
  TextColumn get idNumber => text().nullable()();

  TextColumn get phone => text().nullable()();

  BoolColumn get tabEnabled => boolean().withDefault(const Constant(false))();

  /// Céntimos. `0` means no explicit limit. It **warns, it does not block**
  /// (BR-82): she knows her customers better than the system does.
  IntColumn get creditLimit => integer().withDefault(const Constant(0))();

  /// Derived cache of charges minus payments — INV-22, same nature as
  /// `products.current_stock`: the movements are the truth.
  IntColumn get tabBalance => integer().withDefault(const Constant(0))();

  TextColumn get notes => text().nullable()();
}
