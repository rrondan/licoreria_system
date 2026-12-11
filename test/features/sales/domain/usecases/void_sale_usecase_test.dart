import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/sales/domain/usecases/void_sale_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/sales_mocks.dart';
import '../../../../support/user_fixtures.dart';

void main() {
  late MockSalesRepository repository;

  setUp(() {
    repository = MockSalesRepository();
    when(
      () => repository.voidSale(
        saleId: any(named: 'saleId'),
        reason: any(named: 'reason'),
        userId: any(named: 'userId'),
        mayVoidOthers: any(named: 'mayVoidOthers'),
        allowOverdraw: any(named: 'allowOverdraw'),
      ),
    ).thenAnswer((_) async => const Success(null));
  });

  VoidSaleUseCase build(CurrentUser user) => VoidSaleUseCase(repository, user);

  VoidSaleParams params({String reason = 'Se equivocó'}) =>
      VoidSaleParams(saleId: 'sale-1', reason: reason, allowOverdraw: false);

  Future<AppError> refusal(CurrentUser user, VoidSaleParams p) async {
    final result = await build(user)(p);
    verifyNever(
      () => repository.voidSale(
        saleId: any(named: 'saleId'),
        reason: any(named: 'reason'),
        userId: any(named: 'userId'),
        mayVoidOthers: any(named: 'mayVoidOthers'),
        allowOverdraw: any(named: 'allowOverdraw'),
      ),
    );
    return (result as Error<void, AppError>).error;
  }

  test('BR-24, BR-112: voids with the reason trimmed and who did it; an '
      'assistant may not void others\' sales (BR-110)', () async {
    // Act
    final result = await build(signedInAssistant())(
      params(reason: '  Se equivocó  '),
    );

    // Assert
    expect(result, isA<Success<void, AppError>>());
    verify(
      () => repository.voidSale(
        saleId: 'sale-1',
        reason: 'Se equivocó',
        userId: 'user-assistant',
        mayVoidOthers: false,
        allowOverdraw: false,
      ),
    ).called(1);
  });

  test('BR-110: the administrator may void anyone\'s sale', () async {
    // Act
    await build(signedInAdmin())(params());

    // Assert
    verify(
      () => repository.voidSale(
        saleId: 'sale-1',
        reason: 'Se equivocó',
        userId: 'user-admin',
        mayVoidOthers: true,
        allowOverdraw: false,
      ),
    ).called(1);
  });

  test('INV-13: a void without a reason is refused', () async {
    final error = await refusal(signedInAdmin(), params(reason: '   '));
    expect(error.code, 'INV-13');
  });

  test('BR-112: nobody signed in voids nothing', () async {
    final error = await refusal(CurrentUser(), params());
    expect(error.code, 'BR-112');
  });
}
