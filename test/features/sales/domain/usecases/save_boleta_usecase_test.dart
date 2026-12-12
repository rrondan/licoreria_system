import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/sales/domain/usecases/save_boleta_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/boleta_fixtures.dart';
import '../../../../support/sales_mocks.dart';
import '../../../../support/user_fixtures.dart';

void main() {
  late MockSalesRepository repository;
  const params = SaveBoletaParams(saleId: 'sale-1', boleta: testBoleta);

  setUp(() {
    repository = MockSalesRepository();
    when(
      () => repository.saveBoleta(
        saleId: any(named: 'saleId'),
        boleta: any(named: 'boleta'),
      ),
    ).thenAnswer((_) async => const Success(null));
  });

  test('BR-110: both roles record a Boleta', () async {
    for (final user in [signedInAdmin(), signedInAssistant()]) {
      final result = await SaveBoletaUseCase(repository, user)(params);
      expect(result.errorOrNull, isNull);
    }
    verify(() => repository.saveBoleta(saleId: 'sale-1', boleta: testBoleta))
        .called(2);
  });

  test('BR-112: nobody signed in records nothing', () async {
    // Act
    final result = await SaveBoletaUseCase(repository, CurrentUser())(params);

    // Assert
    expect(result.errorOrNull?.code, 'BR-112');
    verifyNever(
      () => repository.saveBoleta(
        saleId: any(named: 'saleId'),
        boleta: any(named: 'boleta'),
      ),
    );
  });
}
