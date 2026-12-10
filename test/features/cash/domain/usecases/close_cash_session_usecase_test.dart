import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/cash/domain/usecases/close_cash_session_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/cash_fixtures.dart';
import '../../../../support/cash_mocks.dart';
import '../../../../support/user_fixtures.dart';

void main() {
  late MockCashRepository repository;

  setUp(() {
    repository = MockCashRepository();
    when(
      () => repository.closeSession(
        countedAmount: any(named: 'countedAmount'),
        notes: any(named: 'notes'),
        userId: any(named: 'userId'),
      ),
    ).thenAnswer((_) async => Success(buildCashSession()));
  });

  test('should close with the one total she counted and her note, '
      'trimmed (BR-72, BR-78)', () async {
    // Act
    await CloseCashSessionUseCase(repository, signedInAssistant())(
      const CloseCashSessionParams(
        countedAmount: 6950,
        notes: ' Faltó un sol ',
      ),
    );

    // Assert
    verify(
      () => repository.closeSession(
        countedAmount: 6950,
        notes: 'Faltó un sol',
        userId: 'user-assistant',
      ),
    ).called(1);
  });

  test('should store a blank note as none', () async {
    // Act
    await CloseCashSessionUseCase(repository, signedInAdmin())(
      const CloseCashSessionParams(countedAmount: 7000, notes: '  '),
    );

    // Assert
    verify(
      () => repository.closeSession(
        countedAmount: 7000,
        notes: null,
        userId: 'user-admin',
      ),
    ).called(1);
  });

  test('should accept an empty drawer', () async {
    // Act
    final result = await CloseCashSessionUseCase(repository, signedInAdmin())(
      const CloseCashSessionParams(countedAmount: 0),
    );

    // Assert
    expect(result, isA<Success<Object?, AppError>>());
  });

  test('should refuse a negative count', () async {
    // Act
    final result = await CloseCashSessionUseCase(repository, signedInAdmin())(
      const CloseCashSessionParams(countedAmount: -100),
    );

    // Assert
    expect(result.errorOrNull?.code, 'amount');
  });

  test('BR-112: should refuse when nobody is signed in', () async {
    // Act
    final result = await CloseCashSessionUseCase(repository, CurrentUser())(
      const CloseCashSessionParams(countedAmount: 7000),
    );

    // Assert
    expect(result.errorOrNull?.code, 'BR-112');
  });
}
