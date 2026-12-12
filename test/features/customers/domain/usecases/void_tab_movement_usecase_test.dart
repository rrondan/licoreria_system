import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/customers/domain/usecases/void_tab_movement_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/customers_mocks.dart';
import '../../../../support/user_fixtures.dart';

void main() {
  late MockCustomersRepository repository;

  setUp(() {
    repository = MockCustomersRepository();
    when(
      () => repository.voidMovement(
        movementId: any(named: 'movementId'),
        reason: any(named: 'reason'),
        userId: any(named: 'userId'),
        mayVoidOthers: any(named: 'mayVoidOthers'),
        mayManageCustomers: any(named: 'mayManageCustomers'),
        allowOverdraw: any(named: 'allowOverdraw'),
      ),
    ).thenAnswer((_) async => const Success(null));
  });

  Future<Result<void, AppError>> voidIt(
    CurrentUser user, {
    String reason = ' Error ',
  }) => VoidTabMovementUseCase(repository, user)(
    VoidTabMovementParams(
      movementId: 'payment-1',
      reason: reason,
      allowOverdraw: false,
    ),
  );

  test('BR-83, BR-110: sends who voids and what their role allows', () async {
    for (final (user, id, may) in [
      (signedInAdmin(), 'user-admin', true),
      (signedInAssistant(), 'user-assistant', false),
    ]) {
      // Act
      final result = await voidIt(user);

      // Assert
      expect(result, const Success<void, AppError>(null));
      verify(
        () => repository.voidMovement(
          movementId: 'payment-1',
          reason: 'Error',
          userId: id,
          mayVoidOthers: may,
          mayManageCustomers: may,
          allowOverdraw: false,
        ),
      ).called(1);
    }
  });

  test('BR-83: nobody signed in, or no reason, is refused', () async {
    final nobody = await voidIt(CurrentUser());
    final noReason = await voidIt(signedInAdmin(), reason: '  ');
    expect(nobody.errorOrNull?.code, 'BR-112');
    expect(noReason.errorOrNull?.code, 'BR-83');
    verifyZeroInteractions(repository);
  });
}
