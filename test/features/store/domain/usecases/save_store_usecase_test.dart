import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/store/store_presence.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/store/constants/store_strings.dart';
import 'package:licoreria_system/features/store/domain/usecases/save_store_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/store_fixtures.dart';
import '../../../../support/store_mocks.dart';
import '../../../../support/user_fixtures.dart';

void main() {
  late MockStoreRepository repository;
  late StorePresence presence;

  setUpAll(() => registerFallbackValue(buildStore()));

  setUp(() {
    repository = MockStoreRepository();
    presence = StorePresence(isSetUp: false);
    when(
      () => repository.saveStore(any(), isFirstRun: any(named: 'isFirstRun')),
    ).thenAnswer((_) async => const Success(null));
  });

  SaveStoreUseCase useCase([CurrentUser? user]) =>
      SaveStoreUseCase(repository, user ?? CurrentUser(), presence);

  test('BR-121: captures the store with nobody signed in, trimmed, and says '
      'it is there', () async {
    // Act
    final result = await useCase()(
      buildStore(
        tradeName: ' Licorería Prueba ',
        ruc: ' $validRuc',
        address: 'Av. Ficticia 123 ',
        phone: '  ',
        receiptFooter: ' ',
      ),
    );

    // Assert
    expect(result, isA<Success<void, AppError>>());
    verify(
      () => repository.saveStore(
        buildStore(phone: null, receiptFooter: null),
        isFirstRun: true,
      ),
    ).called(1);
    expect(presence.isSetUp, isTrue);
  });

  test('BR-110: the administrator corrects it, the assistant does '
      'not', () async {
    // Act
    final admin = await useCase(signedInAdmin())(buildStore());
    final assistant = await useCase(signedInAssistant())(buildStore());

    // Assert
    expect(admin, isA<Success<void, AppError>>());
    expect(assistant.errorOrNull?.code, 'BR-113');
    verify(() => repository.saveStore(buildStore(), isFirstRun: false))
        .called(1);
  });

  test('BR-121: refuses what is missing or wrong without writing', () async {
    for (final (store, message) in [
      (buildStore(tradeName: ' '), StoreStrings.tradeNameRequired),
      (buildStore(ruc: '123'), AppStrings.rucLength),
      (buildStore(address: ''), StoreStrings.addressRequired),
      (buildStore(cutoffHour: 0), StoreStrings.cutoffInvalid),
    ]) {
      final result = await useCase()(store);
      expect(result.errorOrNull?.message, message);
    }
    verifyZeroInteractions(repository);
    expect(presence.isSetUp, isFalse);
  });

  test('should not say the store is there when saving fails', () async {
    // Arrange
    const failure = AppError.persistence(
      message: 'No se pudo guardar.',
      code: '10',
      context: 'saveStore',
    );
    when(
      () => repository.saveStore(any(), isFirstRun: any(named: 'isFirstRun')),
    ).thenAnswer((_) async => const Error(failure));

    // Act
    final result = await useCase()(buildStore());

    // Assert
    expect(result.errorOrNull, failure);
    expect(presence.isSetUp, isFalse);
  });
}
