import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/table_mixins.dart';
import 'package:licoreria_system/core/database/tables/cash_sessions_table.dart';
import 'package:licoreria_system/core/database/tables/customers_table.dart';
import 'package:licoreria_system/core/database/tables/users_table.dart';

/// A complete counter transaction.
///
/// **Sales are neither deleted nor edited. They are voided** (BR-24), and voiding
/// generates reversing stock and cash movements rather than removing anything.
/// INV-13 is the row `CHECK` that makes a void without a reason impossible: a
/// cancelled sale with no explanation is the shape a covered shortfall takes.
///
/// `receipt_number` is a separate integer sequence rather than the UUID, because the
/// shopkeeper needs a short number she can read out and search for. It is `UNIQUE`
/// and never reused — a voided sale keeps its number and the gap is auditable
/// (BR-25, INV-12).
///
/// `discount` exists and is switched off (BR-26). The column is here so that turning
/// it on later needs no migration; there is no UI for it and will not be until the
/// store starts haggling.
///
/// **`idx_sale_session`** (v6, PR #11 review): the sales list reads the open
/// session's sales on every write to the tables it watches.
@TableIndex(name: 'idx_sale_session', columns: {#cashSessionId})
class SalesTable extends Table with AuditedTable {
  @override
  String get tableName => 'sales';

  /// Global sequence, computed as `MAX + 1` inside the sale transaction and
  /// including voided sales (INV-12).
  IntColumn get receiptNumber => integer().unique()();

  /// Every sale belongs to a session, and to an **open** one — INV-11. The foreign
  /// key guarantees it exists; that it is open is the repository's job, because it
  /// is a fact about another row's state.
  TextColumn get cashSessionId => text().references(CashSessionsTable, #id)();

  IntColumn get occurredAt => integer()();

  /// Céntimos. Includes chilled surcharges and returnable deposits.
  IntColumn get subtotal => integer()();

  IntColumn get discount => integer().withDefault(const Constant(0))();

  IntColumn get total => integer()();

  /// Mandatory when any payment is `tab` — INV-23, BR-80.
  TextColumn get customerId =>
      text().nullable().references(CustomersTable, #id)();

  /// `'none'` or `'boleta'`. The system **records** the physical Boleta filled in
  /// from the SUNAT-authorized book; it neither generates nor prints one (BR-41).
  /// NRUS is not required to issue electronic documents, and cannot issue invoices
  /// at all (BR-44) — which is why there is no `invoice` value here.
  TextColumn get issuedDocument => text().withDefault(const Constant('none'))();

  TextColumn get documentSeries => text().nullable()();

  TextColumn get documentNumber => text().nullable()();

  /// Required above the S/700 threshold when a Boleta is issued (BR-42, INV-14).
  /// Not a `CHECK`, because the threshold lives in `parameters` and changes by
  /// regulation.
  TextColumn get customerIdNumber => text().nullable()();

  /// When the Boleta's series was recorded, which decides the book the next one
  /// is suggested from (BR-41). `updated_at` cannot say it: a void moves it, and
  /// so does correcting the number or the DNI. Added in v7; null with no Boleta.
  IntColumn get boletaRecordedAt => integer().nullable()();

  TextColumn get status => text().withDefault(const Constant('completed'))();

  TextColumn get voidReason => text().nullable()();

  IntColumn get voidedAt => integer().nullable()();

  /// Who made the sale (BR-112). Added in v3 by rebuilding the table, which was
  /// empty in every database at the time.
  TextColumn get userId => text().references(UsersTable, #id)();

  /// Who voided it. Required once the sale is voided — part of INV-13.
  TextColumn get voidedByUserId =>
      text().nullable().references(UsersTable, #id)();

  @override
  List<String> get customConstraints => const [
    "CHECK (status IN ('completed', 'voided'))",
    "CHECK (issued_document IN ('none', 'boleta'))",
    // INV-13 — a voided sale has a reason, a void timestamp and, since v3, the
    // user who voided it.
    "CHECK (status = 'completed' OR (void_reason IS NOT NULL "
        'AND voided_at IS NOT NULL AND voided_by_user_id IS NOT NULL))',
  ];
}
