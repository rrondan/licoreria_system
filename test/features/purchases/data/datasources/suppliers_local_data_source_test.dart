import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/data/datasources/suppliers_local_data_source.dart';
import 'package:licoreria_system/features/purchases/domain/entities/supplier.dart';

import '../../../../support/cash_fixtures.dart';
import '../../../../support/fake_clock.dart';
import '../../../../support/test_database.dart';

/// Registering and editing suppliers — BR-127 — against a real in-memory
/// database: the row and its outbox entry in one transaction (ADR-0029), and
/// no two not deleted with the same name or RUC.
void main() {
  late AppDatabase db;
  late FakeClock clock;
  late SuppliersLocalDataSource dataSource;

  setUp(() {
    db = openTestDatabase();
    clock = FakeClock();
    dataSource = SuppliersLocalDataSource(db, clock, OutboxWriter(db, clock));
  });

  tearDown(() => db.close());

  int now() => clock.now().millisecondsSinceEpoch;

  Future<Supplier> save({
    String? id,
    String name = 'Distribuidora Demo SAC',
    String? ruc,
    String? phone,
    String? notes,
  }) => dataSource.saveSupplier(
    id: id,
    name: name,
    ruc: ruc,
    phone: phone,
    notes: notes,
  );

  Matcher refusedWith(String message) => throwsA(
    isA<AppError>()
        .having((e) => e.code, 'code', 'BR-127')
        .having((e) => e.message, 'message', message),
  );

  Future<List<SyncOutboxTableData>> outbox() =>
      db.select(db.syncOutboxTable).get();

  group('saveSupplier', () {
    test('BR-127: registers a supplier with its outbox insert, whose payload '
        'is exactly the seven columns', () async {
      // Act
      final saved = await save(
        ruc: '20000000001',
        phone: '900 000 000',
        notes: 'Trae los martes',
      );

      // Assert
      final row = await db.select(db.suppliersTable).getSingle();
      expect(row, saved);
      expect(
        (saved.name, saved.ruc, saved.phone, saved.notes),
        (
          'Distribuidora Demo SAC',
          '20000000001',
          '900 000 000',
          'Trae los martes',
        ),
      );
      expect((saved.createdAt, saved.updatedAt), (now(), now()));
      expect(saved.deletedAt, isNull);
      final entry = (await outbox()).single;
      expect(
        (entry.entity, entry.operation, entry.entityId),
        ('suppliers', 'insert', saved.id),
      );
      expect(jsonDecode(entry.payload), {
        'id': saved.id,
        'name': 'Distribuidora Demo SAC',
        'ruc': '20000000001',
        'phone': '900 000 000',
        'notes': 'Trae los martes',
        'createdAt': now(),
        'updatedAt': now(),
      });
    });

    test('an empty RUC is stored NULL', () async {
      // Act
      await save(name: 'Proveedor Sin RUC');

      // Assert
      final row = await db.select(db.suppliersTable).getSingle();
      expect((row.ruc, row.phone, row.notes), (null, null, null));
    });

    test('BR-127: an edit writes the fields and an outbox update, and of the '
        'audit pair changes only updated_at', () async {
      // Arrange
      final created = await save(ruc: '20000000001');
      final createdAt = now();
      clock.current = clock.current.add(const Duration(hours: 1));

      // Act
      final edited = await save(
        id: created.id,
        name: 'Distribuidora Demo',
        ruc: null,
        phone: '900 000 000',
        notes: 'Llamar antes',
      );

      // Assert
      expect(await db.select(db.suppliersTable).getSingle(), edited);
      expect(
        (edited.id, edited.name, edited.ruc, edited.phone, edited.notes),
        (created.id, 'Distribuidora Demo', null, '900 000 000', 'Llamar antes'),
      );
      expect((edited.createdAt, edited.updatedAt), (createdAt, now()));
      final entry = (await outbox()).last;
      expect(
        (entry.entity, entry.operation, entry.entityId),
        ('suppliers', 'update', created.id),
      );
      expect(jsonDecode(entry.payload), {
        'id': created.id,
        'name': 'Distribuidora Demo',
        'ruc': null,
        'phone': '900 000 000',
        'notes': 'Llamar antes',
        'createdAt': createdAt,
        'updatedAt': now(),
      });
    });

    test('INV-26, BR-127: a name already used, ignoring case, accents and the '
        'spaces around it, is refused naming the stored one, and nothing is '
        'written', () async {
      // Arrange
      await save(name: 'Distribuidora Ñuñoa');
      final before = await outbox();

      // Act / Assert
      await expectLater(
        save(name: '  distribuidora ñuñóa '),
        refusedWith(
          AppStrings.replace(PurchasesStrings.supplierNameTaken, {
            'name': 'Distribuidora Ñuñoa',
          }),
        ),
      );
      expect(await db.select(db.suppliersTable).get(), hasLength(1));
      expect(await outbox(), before);
    });

    test('INV-26, BR-127: a RUC already used is refused naming whose it is, '
        'and nothing is written', () async {
      // Arrange
      await save(ruc: '20000000001');
      final before = await outbox();

      // Act / Assert
      await expectLater(
        save(name: 'Otro Proveedor', ruc: '20000000001'),
        refusedWith(
          AppStrings.replace(PurchasesStrings.supplierRucTaken, {
            'name': 'Distribuidora Demo SAC',
          }),
        ),
      );
      expect(await db.select(db.suppliersTable).get(), hasLength(1));
      expect(await outbox(), before);
    });

    test('BR-127: an edit taking another supplier\'s name or RUC is '
        'refused', () async {
      // Arrange
      await save(ruc: '20000000001');
      final other = await save(name: 'Proveedor Sin RUC');

      // Act / Assert
      await expectLater(
        save(id: other.id, name: 'Distribuidora Demo SAC'),
        refusedWith(
          AppStrings.replace(PurchasesStrings.supplierNameTaken, {
            'name': 'Distribuidora Demo SAC',
          }),
        ),
      );
      await expectLater(
        save(id: other.id, name: 'Proveedor Sin RUC', ruc: '20000000001'),
        refusedWith(
          AppStrings.replace(PurchasesStrings.supplierRucTaken, {
            'name': 'Distribuidora Demo SAC',
          }),
        ),
      );
    });

    test('BR-127: editing without changing the name or the RUC is not a '
        'duplicate of itself', () async {
      // Arrange
      final created = await save(ruc: '20000000001');

      // Act
      final edited = await save(
        id: created.id,
        name: 'distribuidora demo sac',
        ruc: '20000000001',
        phone: '900 000 000',
      );

      // Assert
      expect(edited.phone, '900 000 000');
    });

    test('BR-127: a deleted supplier\'s name and RUC are not '
        'duplicates', () async {
      // Arrange
      final gone = await save(ruc: '20000000001');
      await db.customStatement(
        "UPDATE suppliers SET deleted_at = 5 WHERE id = '${gone.id}'",
      );

      // Act
      final saved = await save(ruc: '20000000001');

      // Assert
      expect(saved.id, isNot(gone.id));
    });

    test('editing a supplier that is not there, or deleted, is refused and '
        'writes nothing', () async {
      // Arrange
      final gone = await save();
      await db.customStatement(
        "UPDATE suppliers SET deleted_at = 5 WHERE id = '${gone.id}'",
      );
      final before = await outbox();

      // Act / Assert
      for (final id in ['supplier-unknown', gone.id]) {
        await expectLater(
          save(id: id, name: 'Otro'),
          throwsA(
            isA<AppError>().having(
              (e) => e.message,
              'message',
              AppStrings.persistenceMissingReference,
            ),
          ),
        );
      }
      expect(
        (await db.select(db.suppliersTable).getSingle()).name,
        'Distribuidora Demo SAC',
      );
      expect(await outbox(), before);
    });

    test('BR-127: a purchase recorded before keeps supplier_id NULL after '
        'suppliers are saved', () async {
      // Arrange
      await insertTestUser(db);
      await db.customStatement(
        'INSERT INTO purchases (id, created_at, updated_at, occurred_at, '
        "document_type, total, user_id) VALUES ('purchase-old', 1, 1, 1, "
        "'none', 0, 'user-admin')",
      );

      // Act
      final saved = await save();
      await save(id: saved.id, name: 'Distribuidora Demo');

      // Assert
      final purchase = await db.select(db.purchasesTable).getSingle();
      expect(purchase.supplierId, isNull);
    });
  });

  group('watchSuppliers', () {
    test('BR-127: lists those not deleted, alphabetically ignoring case and '
        'accents', () async {
      // Arrange
      await save(name: 'Zoila Distribuciones');
      final gone = await save(name: 'Borrado SAC');
      await save(name: 'Ángel Bebidas');
      await save(name: 'bodega Central');
      await db.customStatement(
        "UPDATE suppliers SET deleted_at = 5 WHERE id = '${gone.id}'",
      );

      // Act
      final suppliers = await dataSource.watchSuppliers().first;

      // Assert
      expect(suppliers.map((s) => s.name), [
        'Ángel Bebidas',
        'bodega Central',
        'Zoila Distribuciones',
      ]);
    });
  });
}
