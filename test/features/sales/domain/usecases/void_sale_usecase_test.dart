import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_status.dart';
import 'package:licoreria_system/features/sales/domain/usecases/void_sale_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/sales_fixtures.dart';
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
        allowOverdraw: any(named: 'allowOverdraw'),
      ),
    ).thenAnswer((_) async => const Success(null));
  });

  VoidSaleUseCase build(CurrentUser user) => VoidSaleUseCase(repository, user);

  VoidSaleParams params({
    String userId = 'user-admin',
    String reason = 'Se equivocó',
    SaleStatus status = SaleStatus.completed,
  }) => VoidSaleParams(
    sale: buildSale(userId: userId, status: status),
    reason: reason,
    allowOverdraw: false,
  );

  void verifyNotSent() => verifyNever(
    () => repository.voidSale(
      saleId: any(named: 'saleId'),
      reason: any(named: 'reason'),
      userId: any(named: 'userId'),
      allowOverdraw: any(named: 'allowOverdraw'),
    ),
  );

  Future<AppError> refusal(CurrentUser user, VoidSaleParams p) async {
    final result = await build(user)(p);
    verifyNotSent();
    return (result as Error<void, AppError>).error;
  }

  test('BR-24, BR-112: voids with the reason trimmed and who did it', () async {
    // Act
    final result = await build(signedInAssistant())(
      params(userId: 'user-assistant', reason: '  Se equivocó  '),
    );

    // Assert
    expect(result, isA<Success<void, AppError>>());
    verify(
      () => repository.voidSale(
        saleId: 'sale-1',
        reason: 'Se equivocó',
        userId: 'user-assistant',
        allowOverdraw: false,
      ),
    ).called(1);
  });

  test(
    'BR-110: the administrator voids a sale someone else recorded',
    () async {
      final result = await build(signedInAdmin())(
        params(userId: 'user-assistant'),
      );
      expect(result, isA<Success<void, AppError>>());
    },
  );

  test(
    'BR-110: the assistant cannot void a sale someone else recorded',
    () async {
      final error = await refusal(signedInAssistant(), params());
      expect(error.code, 'BR-110');
      expect(
        error.message,
        'Solo puedes anular tus propias ventas. Pídeselo al administrador.',
      );
    },
  );

  test('INV-13: a void without a reason is refused', () async {
    final error = await refusal(signedInAdmin(), params(reason: '   '));
    expect(error.code, 'INV-13');
  });

  test('BR-24: a sale already voided is refused', () async {
    final error = await refusal(
      signedInAdmin(),
      params(status: SaleStatus.voided),
    );
    expect(error.code, 'BR-24');
  });

  test('BR-112: nobody signed in voids nothing', () async {
    final error = await refusal(CurrentUser(), params());
    expect(error.code, 'BR-112');
  });

  test('canVoid: their own, or any for an administrator', () {
    expect(VoidSaleUseCase.canVoid(buildSale(), signedInAdmin()), isTrue);
    expect(
      VoidSaleUseCase.canVoid(
        buildSale(userId: 'user-assistant'),
        signedInAssistant(),
      ),
      isTrue,
    );
    expect(VoidSaleUseCase.canVoid(buildSale(), signedInAssistant()), isFalse);
    expect(VoidSaleUseCase.canVoid(buildSale(), CurrentUser()), isFalse);
  });
}
