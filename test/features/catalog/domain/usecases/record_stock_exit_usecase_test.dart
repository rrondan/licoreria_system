import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/inventory/stock_exit_type.dart';
import 'package:licoreria_system/core/license/license_status.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/record_stock_exit_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/license_mocks.dart';
import '../../../../support/user_fixtures.dart';

class _MockCatalogRepository extends Mock implements CatalogRepository {}

void main() {
  late _MockCatalogRepository repository;
  late FakeLicensing licensing;

  Future<Result<int, AppError>> anyExit() => repository.recordStockExit(
    productId: any(named: 'productId'),
    type: any(named: 'type'),
    units: any(named: 'units'),
    reason: any(named: 'reason'),
    amount: any(named: 'amount'),
    userId: any(named: 'userId'),
  );

  setUpAll(() => registerFallbackValue(StockExitType.shrinkage));

  setUp(() {
    repository = _MockCatalogRepository();
    licensing = FakeLicensing();
    when(anyExit).thenAnswer((_) async => const Success(5));
  });

  Future<Result<int, AppError>> record({
    StockExitType type = StockExitType.shrinkage,
    int units = 3,
    String reason = 'Se rompió',
    int? amount,
    CurrentUser? by,
  }) => RecordStockExitUseCase(repository, by ?? signedInAdmin(), licensing)(
    RecordStockExitParams(
      productId: 'p1',
      type: type,
      units: units,
      reason: reason,
      amount: amount,
    ),
  );

  Matcher refusedWith(String message) => isA<Error<int, AppError>>().having(
    (e) => e.error.message,
    'message',
    message,
  );

  test('BR-113: should refuse the assistant, and nobody signed in, before '
      'reaching the repository', () async {
    for (final user in [signedInAssistant(), CurrentUser()]) {
      // Act
      final result = await record(by: user);

      // Assert
      expect(result, refusedWith(AppStrings.needsAdministrator));
    }
    verifyNever(anyExit);
  });

  test('BR-62, BR-112: should pass on each type with the trimmed reason and '
      'who is signed in', () async {
    for (final type in StockExitType.values) {
      // Act
      await record(type: type, reason: '  Se rompió al acomodar ');

      // Assert
      verify(
        () => repository.recordStockExit(
          productId: 'p1',
          type: type,
          units: 3,
          reason: 'Se rompió al acomodar',
          amount: null,
          userId: 'user-admin',
        ),
      ).called(1);
    }
  });

  test('BR-62: should refuse units out of 1 to 99,999', () async {
    for (final units in [0, 100000]) {
      expect(
        await record(units: units),
        refusedWith(CatalogStrings.validationExitUnitsInvalid),
      );
    }
    verifyNever(anyExit);
  });

  test('BR-62, INV-19: should refuse a blank reason', () async {
    expect(
      await record(reason: '   '),
      refusedWith(CatalogStrings.validationExitReasonRequired),
    );
    verifyNever(anyExit);
  });

  test('BR-63: should refuse an external withdrawal paid with zero, and pass '
      'on one that was paid', () async {
    // Act & Assert
    expect(
      await record(type: StockExitType.externalWithdrawal, amount: 0),
      refusedWith(CatalogStrings.validationExitAmountZero),
    );
    verifyNever(anyExit);

    // Act
    await record(type: StockExitType.externalWithdrawal, amount: 1250);

    // Assert
    verify(
      () => repository.recordStockExit(
        productId: 'p1',
        type: StockExitType.externalWithdrawal,
        units: 3,
        reason: 'Se rompió',
        amount: 1250,
        userId: 'user-admin',
      ),
    ).called(1);
  });

  test('BR-63: should neither check nor pass on an amount with another '
      'type', () async {
    for (final type in [StockExitType.shrinkage, StockExitType.ownUse]) {
      for (final amount in [0, 1250]) {
        // Act
        final result = await record(type: type, amount: amount);

        // Assert
        expect(result, isA<Success<int, AppError>>());
        verify(
          () => repository.recordStockExit(
            productId: 'p1',
            type: type,
            units: 3,
            reason: 'Se rompió',
            amount: null,
            userId: 'user-admin',
          ),
        ).called(1);
      }
    }
  });

  test('BR-128: what was paid should need a license that sells, and nothing '
      'of the exit be recorded without one', () async {
    final day = DateTime(2027, 3);
    const missing =
        'Falta una licencia vigente para anotar el cobro. Cárgala, o deja el '
        'monto vacío.';
    for (final (status, message) in [
      (const LicenseStatus.none(), missing),
      (LicenseStatus.expired(until: day, now: day), missing),
      (
        LicenseStatus.clockBehind(now: day),
        'La fecha de la computadora está atrasada. Corrígela para anotar el '
            'cobro, o deja el monto vacío.',
      ),
      (
        const LicenseStatus.unreadable(),
        'No se pudo leer la licencia. Deja el monto vacío, o vuelve a abrir '
            'el programa.',
      ),
    ]) {
      licensing.status = status;

      final result = await record(
        type: StockExitType.externalWithdrawal,
        amount: 1250,
      );

      expect(result, refusedWith(message));
      expect(result.errorOrNull?.code, 'BR-128');
    }
    verifyNever(anyExit);
  });

  test('BR-128: an exit with nothing paid should need no license', () async {
    licensing.status = const LicenseStatus.none();

    for (final (type, amount) in [
      (StockExitType.externalWithdrawal, null),
      (StockExitType.shrinkage, 1250),
      (StockExitType.ownUse, 1250),
    ]) {
      expect(
        await record(type: type, amount: amount),
        isA<Success<int, AppError>>(),
      );
    }
    expect(licensing.checks, 0);
  });

  test("BR-62: should answer the repository's stock or error", () async {
    // Act & Assert
    expect(
      await record(),
      isA<Success<int, AppError>>().having((r) => r.data, 'stock', 5),
    );

    // Arrange
    const failure = AppError.business(
      message: 'x',
      code: 'BR-20',
      context: 'recordStockExit',
    );
    when(anyExit).thenAnswer((_) async => const Error(failure));

    // Act & Assert
    expect(
      await record(),
      isA<Error<int, AppError>>().having((r) => r.error, 'error', failure),
    );
  });
}
