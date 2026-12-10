import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/domain/usecases/record_cash_movement_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/cash_fixtures.dart';
import '../../../../support/cash_mocks.dart';
import '../../../../support/user_fixtures.dart';

void main() {
  late MockCashRepository repository;

  setUpAll(() => registerFallbackValue(CashMovementType.withdrawal));

  setUp(() {
    repository = MockCashRepository();
    when(
      () => repository.recordMovement(
        type: any(named: 'type'),
        amount: any(named: 'amount'),
        reason: any(named: 'reason'),
        userId: any(named: 'userId'),
        allowOverdraw: any(named: 'allowOverdraw'),
      ),
    ).thenAnswer((_) async => Success(buildCashMovement()));
  });

  RecordCashMovementUseCase build([CurrentUser? user]) =>
      RecordCashMovementUseCase(repository, user ?? signedInAdmin());

  test('should store a withdrawal negative, with the reason trimmed', () async {
    // Act
    await build()(
      const RecordCashMovementParams(
        type: CashMovementType.withdrawal,
        amount: 3000,
        reason: '  Pago al proveedor ',
      ),
    );

    // Assert
    verify(
      () => repository.recordMovement(
        type: CashMovementType.withdrawal,
        amount: -3000,
        reason: 'Pago al proveedor',
        userId: 'user-admin',
        allowOverdraw: false,
      ),
    ).called(1);
  });

  test('should store a cash deposit positive', () async {
    // Act
    await build(signedInAssistant())(
      const RecordCashMovementParams(
        type: CashMovementType.cashDeposit,
        amount: 2000,
        reason: 'Sencillo',
      ),
    );

    // Assert
    verify(
      () => repository.recordMovement(
        type: CashMovementType.cashDeposit,
        amount: 2000,
        reason: 'Sencillo',
        userId: 'user-assistant',
        allowOverdraw: false,
      ),
    ).called(1);
  });

  test('BR-77: should pass her confirmation of an overdraw on', () async {
    // Act
    await build()(
      const RecordCashMovementParams(
        type: CashMovementType.withdrawal,
        amount: 90000,
        reason: 'Pago',
        allowOverdraw: true,
      ),
    );

    // Assert
    verify(
      () => repository.recordMovement(
        type: CashMovementType.withdrawal,
        amount: -90000,
        reason: 'Pago',
        userId: 'user-admin',
        allowOverdraw: true,
      ),
    ).called(1);
  });

  test('BR-73: should refuse a movement without a reason', () async {
    // Act
    final result = await build()(
      const RecordCashMovementParams(
        type: CashMovementType.withdrawal,
        amount: 3000,
        reason: '   ',
      ),
    );

    // Assert
    expect(result.errorOrNull?.code, 'BR-73');
    verifyNever(
      () => repository.recordMovement(
        type: any(named: 'type'),
        amount: any(named: 'amount'),
        reason: any(named: 'reason'),
        userId: any(named: 'userId'),
        allowOverdraw: any(named: 'allowOverdraw'),
      ),
    );
  });

  test('should refuse an amount of zero', () async {
    // Act
    final result = await build()(
      const RecordCashMovementParams(
        type: CashMovementType.cashDeposit,
        amount: 0,
        reason: 'Nada',
      ),
    );

    // Assert
    expect(result.errorOrNull?.code, 'amount');
  });

  test('BR-112: should refuse when nobody is signed in', () async {
    // Act
    final result = await build(CurrentUser())(
      const RecordCashMovementParams(
        type: CashMovementType.cashDeposit,
        amount: 1000,
        reason: 'Sencillo',
      ),
    );

    // Assert
    expect(result.errorOrNull?.code, 'BR-112');
  });
}
