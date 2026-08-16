import 'package:drift/drift.dart';

/// Regulatory values that change by law — BR-53, and the reason INV-14 cannot be a
/// `CHECK`.
///
/// The NRUS thresholds and flat fees are set by SUNAT and are revised. They do not
/// belong in code, and they do not belong in `store` either: they are not the
/// store's data, they are the tax regime's. That distinction has a concrete
/// consequence — on **factory reset** `store` is emptied and this table is
/// **preserved** (`docs/domain/03-test-data.md`).
///
/// **No threshold is ever written as a literal in code.** A `70000` appearing in a
/// condition is a defect: it is read from here.
///
/// The primary key is the parameter's own key, and the audit trio is present: these
/// rows are long-lived configuration, edited rather than consumed, so the ephemeral
/// exception of `01-data-model.md` does not apply to them.
class ParametersTable extends Table {
  @override
  String get tableName => 'parameters';

  /// A stable identifier referenced from code — `monthly_threshold_cat2`,
  /// `id_number_threshold`. Natural and stable, so it is the key: this table does
  /// not sync and its rows are not business entities.
  TextColumn get key => text()();

  /// **Céntimos**, like all money in the system. S/8,000 is `800000`.
  IntColumn get value => integer()();

  /// Shown on the settings screen, so the shopkeeper knows what she is changing.
  TextColumn get description => text()();

  IntColumn get createdAt => integer()();

  IntColumn get updatedAt => integer()();

  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
