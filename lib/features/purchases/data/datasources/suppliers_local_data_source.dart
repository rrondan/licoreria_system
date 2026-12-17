import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/core/utils/search_text.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/data/datasources/purchases_outbox_serializer.dart';
import 'package:licoreria_system/features/purchases/domain/entities/supplier.dart';

/// Registers and edits suppliers — BR-127.
///
/// The row and its outbox entry are written in one transaction (ADR-0029),
/// and the duplicates are checked inside it, whatever the use case checked.
@lazySingleton
class SuppliersLocalDataSource extends BaseLocalDataSource {
  const SuppliersLocalDataSource(super.database, this._clock, this._outbox);

  final Clock _clock;
  final OutboxWriter _outbox;

  static const String _entity = 'suppliers';

  /// The repository deduplicates what comes out (ADR-0033).
  Stream<List<Supplier>> watchSuppliers() =>
      (database.select(database.suppliersTable)
            ..where((s) => s.deletedAt.isNull())
            ..orderBy([(s) => OrderingTerm(expression: s.id)]))
          .watch()
          .map((rows) => SearchText.alphabetical(rows, textOf: (s) => s.name));

  /// See `SuppliersRepository.saveSupplier`.
  Future<Supplier> saveSupplier({
    required String? id,
    required String name,
    required String? ruc,
    required String? phone,
    required String? notes,
  }) => transaction(() async {
    const context = 'saveSupplier';
    if (id != null) await _requireSupplier(id, context);
    await _refuseDuplicates(id: id, name: name, ruc: ruc, context: context);

    final now = _clock.now().millisecondsSinceEpoch;
    if (id == null) {
      final supplier = await database
          .into(database.suppliersTable)
          .insertReturning(
            SuppliersTableCompanion.insert(
              name: name,
              ruc: Value(ruc),
              phone: Value(phone),
              notes: Value(notes),
              createdAt: now,
              updatedAt: now,
            ),
          );
      await _writeOutbox(supplier, operation: 'insert');
      return supplier;
    }
    await (database.update(
      database.suppliersTable,
    )..where((s) => s.id.equals(id))).write(
      SuppliersTableCompanion(
        name: Value(name),
        ruc: Value(ruc),
        phone: Value(phone),
        notes: Value(notes),
        updatedAt: Value(now),
      ),
    );
    final supplier = await _requireSupplier(id, context);
    await _writeOutbox(supplier, operation: 'update');
    return supplier;
  }, context: 'saveSupplier');

  /// BR-127: no other supplier not deleted has [name], compared as
  /// `SearchText` does with the spaces around it left out, nor [ruc].
  Future<void> _refuseDuplicates({
    required String? id,
    required String name,
    required String? ruc,
    required String context,
  }) async {
    final others = [
      for (final supplier in await (database.select(
        database.suppliersTable,
      )..where((s) => s.deletedAt.isNull())).get())
        if (supplier.id != id) supplier,
    ];
    final typed = SearchText.normalize(name.trim());
    for (final other in others) {
      if (SearchText.normalize(other.name.trim()) == typed) {
        throw _taken(PurchasesStrings.supplierNameTaken, other, context);
      }
    }
    if (ruc == null) return;
    for (final other in others) {
      if (other.ruc == ruc) {
        throw _taken(PurchasesStrings.supplierRucTaken, other, context);
      }
    }
  }

  static AppError _taken(String message, Supplier other, String context) =>
      AppError.business(
        message: AppStrings.replace(message, {'name': other.name}),
        code: 'BR-127',
        context: context,
      );

  Future<Supplier> _requireSupplier(String id, String context) async {
    final supplier = await (database.select(
      database.suppliersTable,
    )..where((s) => s.id.equals(id) & s.deletedAt.isNull())).getSingleOrNull();
    if (supplier != null) return supplier;
    throw AppErrorFactories.persistenceMissingReference(
      code: _entity,
      context: context,
    );
  }

  Future<void> _writeOutbox(Supplier supplier, {required String operation}) =>
      _outbox.write(
        entity: _entity,
        entityId: supplier.id,
        operation: operation,
        payload: PurchasesOutboxSerializer.supplier(supplier),
      );
}
