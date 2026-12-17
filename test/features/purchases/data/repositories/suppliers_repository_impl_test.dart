import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/purchases/data/datasources/suppliers_local_data_source.dart';
import 'package:licoreria_system/features/purchases/data/repositories/suppliers_repository_impl.dart';
import 'package:licoreria_system/features/purchases/domain/entities/supplier.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/purchases_fixtures.dart';

class _MockSuppliersLocalDataSource extends Mock
    implements SuppliersLocalDataSource {}

void main() {
  late _MockSuppliersLocalDataSource dataSource;
  late SuppliersRepositoryImpl repository;

  setUp(() {
    dataSource = _MockSuppliersLocalDataSource();
    repository = SuppliersRepositoryImpl(dataSource);
  });

  test('ADR-0033: absorbs a re-emission of the same suppliers', () async {
    // Arrange
    when(dataSource.watchSuppliers).thenAnswer(
      (_) => Stream.fromIterable([
        // drift re-emits on every write to the table, as new lists.
        [buildSupplier()],
        [buildSupplier()],
        [buildSupplier(name: 'Distribuidora Demo')],
      ]),
    );

    // Act
    final emitted = await repository.watchSuppliers().toList();

    // Assert
    expect(emitted, [
      [buildSupplier()],
      [buildSupplier(name: 'Distribuidora Demo')],
    ]);
  });

  test('should return the saved supplier', () async {
    // Arrange
    when(
      () => dataSource.saveSupplier(
        id: null,
        name: 'Distribuidora Demo SAC',
        ruc: null,
        phone: null,
        notes: null,
      ),
    ).thenAnswer((_) async => buildSupplier());

    // Act
    final result = await repository.saveSupplier(
      id: null,
      name: 'Distribuidora Demo SAC',
      ruc: null,
      phone: null,
      notes: null,
    );

    // Assert
    expect(result, Success<Supplier, AppError>(buildSupplier()));
  });

  test('should re-propagate the datasource\'s error unchanged', () async {
    // Arrange
    const taken = AppError.business(
      message: 'Ese RUC ya es de Distribuidora Demo SAC.',
      code: 'BR-127',
      context: 'saveSupplier',
    );
    when(
      () => dataSource.saveSupplier(
        id: any(named: 'id'),
        name: any(named: 'name'),
        ruc: any(named: 'ruc'),
        phone: any(named: 'phone'),
        notes: any(named: 'notes'),
      ),
    ).thenThrow(taken);

    // Act
    final result = await repository.saveSupplier(
      id: null,
      name: 'Otro',
      ruc: '20000000001',
      phone: null,
      notes: null,
    );

    // Assert
    expect(result, const Error<Supplier, AppError>(taken));
  });
}
