import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/table_mixins.dart';

/// The store's own details — a single row, captured by the first-run wizard.
///
/// **These values are never versioned.** The repository is public and part of a
/// portfolio; the real trade name, RUC, address and phone live only in the database
/// on the store's PC. The seeded values are deliberately invalid
/// (`docs/domain/03-test-data.md`).
///
/// The primary key is the constant `'store'` rather than a UUID, and the `CHECK`
/// below is what makes "single row" a property of the schema instead of a
/// convention. See the PK exception in `01-data-model.md`.
class StoreTable extends Table with AuditedTable {
  @override
  String get tableName => 'store';

  /// Printed as the receipt header.
  TextColumn get tradeName => text()();

  /// Eleven digits. Not validated by the schema: a `CHECK` on length would reject
  /// the deliberately invalid `00000000000` the demo seed uses, and the real
  /// validation belongs to the wizard that captures it.
  TextColumn get ruc => text()();

  TextColumn get address => text()();

  TextColumn get phone => text().nullable()();

  /// `'1'` or `'2'` — the NRUS category, which determines the flat fee (BR-50).
  /// Stored as the digit it is called by, not as an index.
  TextColumn get nrusCategory =>
      text().check(nrusCategory.isIn(const ['1', '2']))();

  /// Minutes since midnight. `300` is 05:00 — the moment a new **business day**
  /// begins (ADR-0030). The store sometimes trades until 1 a.m., so a sale at 00:30
  /// belongs to the previous day, and every report and cash close groups by that
  /// rather than by the calendar date.
  IntColumn get cutoffHour => integer().withDefault(const Constant(300))();

  /// Off by default: the store does not haggle today (BR-26). The column exists so
  /// that switching it on later needs no migration; no UI is built until then.
  BoolColumn get discountEnabled =>
      boolean().withDefault(const Constant(false))();

  TextColumn get receiptFooter => text().nullable()();

  @override
  List<String> get customConstraints => const [
    // The single-row guarantee. Without it, "one store" is a habit.
    "CHECK (id = 'store')",
  ];
}
