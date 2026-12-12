import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/logging/app_logger.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/printing/domain/usecases/receipt_printing_service.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/printing_mocks.dart';

class _MockAppLogger extends Mock implements AppLogger {}

/// The printing feature's side of `ReceiptPrinting`.
void main() {
  late MockPrintQueueRepository queue;
  late _MockAppLogger logger;
  late ReceiptPrintingService service;

  const failure = AppError.persistence(
    message: 'db',
    code: null,
    context: null,
  );

  setUp(() {
    queue = MockPrintQueueRepository();
    logger = _MockAppLogger();
    service = ReceiptPrintingService(queue, logger);
  });

  void queueAnswers(Result<void, AppError> result) => when(
    () => queue.enqueueSaleReceipt(
      saleId: any(named: 'saleId'),
      change: any(named: 'change'),
      reprint: any(named: 'reprint'),
    ),
  ).thenAnswer((_) async => result);

  test('printSale should queue the receipt with its change', () async {
    // Arrange
    queueAnswers(const Success(null));

    // Act
    await service.printSale('sale-1', change: 1300);

    // Assert
    verify(
      () => queue.enqueueSaleReceipt(
        saleId: 'sale-1',
        change: 1300,
        reprint: false,
      ),
    ).called(1);
    verifyZeroInteractions(logger);
  });

  test('prohibition 10: a receipt that cannot be queued is logged, not '
      'thrown', () async {
    // Arrange
    queueAnswers(const Error(failure));

    // Act
    await service.printSale('sale-1', change: 0);

    // Assert
    verify(
      () => logger.e(
        any(),
        error: failure,
        stackTrace: any(named: 'stackTrace'),
      ),
    ).called(1);
  });

  group('the closing summary — BR-74', () {
    void closeAnswers(Result<void, AppError> result) => when(
      () => queue.enqueueSessionClose(
        sessionId: any(named: 'sessionId'),
        reprint: any(named: 'reprint'),
      ),
    ).thenAnswer((_) async => result);

    test('printSessionClose should queue that session', () async {
      // Arrange
      closeAnswers(const Success(null));

      // Act
      await service.printSessionClose('session-1');

      // Assert
      verify(
        () => queue.enqueueSessionClose(sessionId: 'session-1', reprint: false),
      ).called(1);
      verifyZeroInteractions(logger);
    });

    test('prohibition 10: one that cannot be queued is logged, not '
        'thrown', () async {
      // Arrange
      closeAnswers(const Error(failure));

      // Act
      await service.printSessionClose('session-1');

      // Assert
      verify(
        () => logger.e(
          any(),
          error: failure,
          stackTrace: any(named: 'stackTrace'),
        ),
      ).called(1);
    });

    test('reprintLastClose should queue the latest one as a reprint, and say '
        'how it went', () async {
      // Arrange
      closeAnswers(const Error(failure));

      // Act
      final result = await service.reprintLastClose();

      // Assert
      expect(result, const Error<void, AppError>(failure));
      verify(() => queue.enqueueSessionClose(sessionId: null, reprint: true))
          .called(1);
    });
  });

  test('reprintSale should queue a reprint, with no change, and say how it '
      'went', () async {
    // Arrange
    queueAnswers(const Error(failure));

    // Act
    final result = await service.reprintSale('sale-1');

    // Assert
    expect(result, const Error<void, AppError>(failure));
    verify(
      () => queue.enqueueSaleReceipt(
        saleId: 'sale-1',
        change: null,
        reprint: true,
      ),
    ).called(1);
  });
}
