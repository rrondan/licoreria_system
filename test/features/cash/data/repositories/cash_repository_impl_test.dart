import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/cash/data/repositories/cash_repository_impl.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/cash_fixtures.dart';
import '../../../../support/cash_mocks.dart';

void main() {
  late MockCashLocalDataSource dataSource;
  late CashRepositoryImpl repository;

  setUp(() {
    dataSource = MockCashLocalDataSource();
    repository = CashRepositoryImpl(dataSource);
  });

  test('ADR-0033: should not re-emit a session that did not change', () async {
    // Arrange — the trigger query re-runs on writes the screen does not see.
    when(() => dataSource.watchOpenSession()).thenAnswer(
      (_) => Stream.fromIterable([
        null,
        buildOpenSession(),
        buildOpenSession(),
        buildOpenSession(movements: [buildCashMovement()]),
      ]),
    );

    // Act
    final emitted = await repository.watchOpenSession().toList();

    // Assert
    expect(emitted, [
      null,
      buildOpenSession(),
      buildOpenSession(movements: [buildCashMovement()]),
    ]);
  });

  test('ADR-0033: should say only once that a close exists', () async {
    // Arrange
    when(() => dataSource.watchHasClosedSession())
        .thenAnswer((_) => Stream.fromIterable([false, true, true]));

    // Act & assert
    expect(await repository.watchHasClosedSession().toList(), [false, true]);
  });

  test('should wrap the opened session in Success', () async {
    // Arrange
    final session = buildCashSession();
    when(() => dataSource.openSession(openingFloat: 5000, userId: 'user-admin'))
        .thenAnswer((_) async => session);

    // Act
    final result = await repository.openSession(
      openingFloat: 5000,
      userId: 'user-admin',
    );

    // Assert
    expect(result.dataOrNull, session);
  });

  test('should pass the datasource business error on, unchanged', () async {
    // Arrange
    const refused = AppError.business(
      message: 'Ya hay una caja abierta.',
      code: 'BR-70',
      context: 'openSession',
    );
    when(() => dataSource.openSession(openingFloat: 0, userId: 'user-admin'))
        .thenThrow(refused);

    // Act
    final result = await repository.openSession(
      openingFloat: 0,
      userId: 'user-admin',
    );

    // Assert
    expect(result.errorOrNull, refused);
  });

  test(
    'should hand a movement and its overdraw confirmation through',
    () async {
      // Arrange
      final movement = buildCashMovement(
        type: CashMovementType.withdrawal,
        amount: -9000,
      );
      when(
        () => dataSource.recordMovement(
          type: CashMovementType.withdrawal,
          amount: -9000,
          reason: 'Pago',
          userId: 'user-admin',
          allowOverdraw: true,
        ),
      ).thenAnswer((_) async => movement);

      // Act
      final result = await repository.recordMovement(
        type: CashMovementType.withdrawal,
        amount: -9000,
        reason: 'Pago',
        userId: 'user-admin',
        allowOverdraw: true,
      );

      // Assert
      expect(result.dataOrNull, movement);
    },
  );

  test('should hand the count and the note through', () async {
    // Arrange
    final closed = buildCashSession();
    when(
      () => dataSource.closeSession(
        countedAmount: 6000,
        notes: 'Nota',
        userId: 'user-admin',
        consolidatedBoleta: null,
      ),
    ).thenAnswer((_) async => closed);

    // Act
    final result = await repository.closeSession(
      countedAmount: 6000,
      notes: 'Nota',
      userId: 'user-admin',
      consolidatedBoleta: null,
    );

    // Assert
    expect(result.dataOrNull, closed);
  });
}
