import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/app_database.dart';

/// The eight rows of `parameters`, seeded when the database is created.
///
/// **These are not demo data and they do not depend on `--dart-define=SEED`.** They
/// are the NRUS thresholds and flat fees, which are set by SUNAT and revised by
/// regulation (BR-53). They are seeded on `onCreate` because a database without them
/// cannot answer whether the monthly threshold is close, and on **factory reset they
/// are preserved** while `store` is emptied — they are the tax regime's data, not
/// the store's (`docs/domain/03-test-data.md`).
///
/// **No threshold is ever written as a literal in code.** If a `70000` turns up in a
/// condition, that is a defect: it is read from here. This file is the one place the
/// numbers appear, and it exists so that the settings screen can change them without
/// a release.
abstract final class RegulatoryParameters {
  /// Céntimos throughout, like all money in the system.
  static const List<({String key, int value, String description})> all = [
    (
      key: 'monthly_threshold_cat1',
      value: 500000,
      description: 'Tope mensual de la categoría 1 del NRUS (S/ 5,000)',
    ),
    (
      key: 'monthly_threshold_cat2',
      value: 800000,
      description: 'Tope mensual de la categoría 2 del NRUS (S/ 8,000)',
    ),
    (
      key: 'annual_income_threshold',
      value: 9600000,
      description: 'Tope anual de ingresos del NRUS (S/ 96,000)',
    ),
    (
      key: 'annual_purchase_threshold',
      value: 9600000,
      description: 'Tope anual de compras del NRUS (S/ 96,000)',
    ),
    (
      key: 'flat_fee_cat1',
      value: 2000,
      description: 'Cuota mensual de la categoría 1 (S/ 20)',
    ),
    (
      key: 'flat_fee_cat2',
      value: 5000,
      description: 'Cuota mensual de la categoría 2 (S/ 50)',
    ),
    (
      key: 'id_number_threshold',
      value: 70000,
      description:
          'Monto desde el cual la boleta exige el DNI del cliente (S/ 700)',
    ),
    (
      key: 'document_threshold',
      value: 500,
      description:
          'Monto desde el cual es obligatorio emitir comprobante (S/ 5)',
    ),
  ];

  /// Inserts the eight rows, skipping any that already exist.
  ///
  /// Idempotent so that it is safe to call after a factory reset, which drops the
  /// business tables and leaves this one standing.
  static Future<void> apply(AppDatabase database, {required int now}) async {
    await database.batch((batch) {
      batch.insertAll(
        database.parametersTable,
        [
          for (final parameter in all)
            ParametersTableCompanion.insert(
              key: parameter.key,
              value: parameter.value,
              description: parameter.description,
              createdAt: now,
              updatedAt: now,
            ),
        ],
        mode: InsertMode.insertOrIgnore,
      );
    });
  }
}
