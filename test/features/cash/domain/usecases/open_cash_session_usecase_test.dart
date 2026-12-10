import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/domain/usecases/open_cash_session_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/cash_fixtures.dart';
import '../../../../support/cash_mocks.dart';
import '../../../../support/user_fixtures.dart';

void main() {
  late MockCashRepository repository;

  setUp(() => repository = MockCashRepository());

  test('should open the session in the name of whoever is signed in', () async {
    // Arrange
    final session = buildCashSession(openedByUserId: 'user-assistant');
    when(
      () =>
          repository.openSession(openingFloat: 5000, userId: 'user-assistant'),
    ).thenAnswer((_) async => Success(session));
    final useCase = OpenCashSessionUseCase(repository, signedInAssistant());

    // Act
    final result = await useCase(
      const OpenCashSessionParams(openingFloat: 5000),
    );

    // Assert — BR-110: the assistant may open it too.
    expect(result.dataOrNull, session);
  });

  test('BR-70: should refuse an empty drawer without reaching the '
      'repository', () async {
    // Arrange
    final useCase = OpenCashSessionUseCase(repository, signedInAdmin());

    // Act
    final result = await useCase(const OpenCashSessionParams(openingFloat: 0));

    // Assert
    expect(result.errorOrNull?.message, CashStrings.validationAmountPositive);
    verifyZeroInteractions(repository);
  });

  test('should refuse a negative float without reaching the '
      'repository', () async {
    // Arrange
    final useCase = OpenCashSessionUseCase(repository, signedInAdmin());

    // Act
    final result = await useCase(const OpenCashSessionParams(openingFloat: -1));

    // Assert
    expect(result.errorOrNull?.code, 'amount');
    verifyZeroInteractions(repository);
  });

  test('BR-112: should refuse when nobody is signed in', () async {
    // Arrange
    final useCase = OpenCashSessionUseCase(repository, CurrentUser());

    // Act
    final result = await useCase(
      const OpenCashSessionParams(openingFloat: 5000),
    );

    // Assert
    expect(result.errorOrNull?.code, 'BR-112');
    verifyZeroInteractions(repository);
  });
}
