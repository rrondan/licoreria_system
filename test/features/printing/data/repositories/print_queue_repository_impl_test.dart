import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/printing/data/datasources/closing_summary_local_data_source.dart';
import 'package:licoreria_system/features/printing/data/datasources/print_queue_local_data_source.dart';
import 'package:licoreria_system/features/printing/data/renderers/esc_pos_receipt_renderer.dart';
import 'package:licoreria_system/features/printing/data/repositories/print_queue_repository_impl.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_type.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/printing_fixtures.dart';

class _MockLocal extends Mock implements PrintQueueLocalDataSource {}

class _MockCloses extends Mock implements ClosingSummaryLocalDataSource {}

/// ADR-0027: rendered once, when queued.
void main() {
  late _MockLocal local;
  late _MockCloses closes;
  late PrintQueueRepositoryImpl repository;
  const renderer = EscPosReceiptRenderer();

  setUpAll(() => registerFallbackValue(PrintJobType.saleReceipt));

  setUp(() {
    local = _MockLocal();
    closes = _MockCloses();
    repository = PrintQueueRepositoryImpl(local, closes, renderer);
    when(
      () => local.insert(
        type: any(named: 'type'),
        saleId: any(named: 'saleId'),
        bytes: any(named: 'bytes'),
      ),
    ).thenAnswer((_) async {});
  });

  test('should queue the receipt\'s bytes, rendered now', () async {
    // Arrange
    final receipt = buildReceipt();
    when(
      () => local.readReceipt(saleId: 'sale-1', change: 1300, reprint: false),
    ).thenAnswer((_) async => receipt);

    // Act
    final result = await repository.enqueueSaleReceipt(
      saleId: 'sale-1',
      change: 1300,
      reprint: false,
    );

    // Assert
    expect(result, isA<Success<void, AppError>>());
    verify(
      () => local.insert(
        type: PrintJobType.saleReceipt,
        saleId: 'sale-1',
        bytes: renderer.render(receipt),
      ),
    ).called(1);
  });

  test('BR-74: a closing summary is queued with no sale, rendered '
      'now', () async {
    // Arrange
    final summary = buildClosingSummary();
    when(() => closes.read(sessionId: 'session-1', reprint: false))
        .thenAnswer((_) async => summary);

    // Act
    final result = await repository.enqueueSessionClose(
      sessionId: 'session-1',
      reprint: false,
    );

    // Assert
    expect(result, isA<Success<void, AppError>>());
    verify(
      () => local.insert(
        type: PrintJobType.sessionClose,
        saleId: null,
        bytes: renderer.renderClosingSummary(summary),
      ),
    ).called(1);
  });

  test('a reprint is queued as one', () async {
    // Arrange
    when(() => local.readReceipt(saleId: 'sale-1', change: null, reprint: true))
        .thenAnswer((_) async => buildReceipt(isReprint: true, change: null));

    // Act
    await repository.enqueueSaleReceipt(
      saleId: 'sale-1',
      change: null,
      reprint: true,
    );

    // Assert
    verify(
      () => local.insert(
        type: PrintJobType.reprint,
        saleId: 'sale-1',
        bytes: any(named: 'bytes'),
      ),
    ).called(1);
  });

  test('a sale that cannot be read queues nothing, and says why', () async {
    // Arrange
    const refusal = AppError.business(
      message: 'No se encontró la venta del ticket.',
      code: 'not-found',
      context: null,
    );
    when(
      () => local.readReceipt(
        saleId: any(named: 'saleId'),
        change: any(named: 'change'),
        reprint: any(named: 'reprint'),
      ),
    ).thenThrow(refusal);

    // Act
    final result = await repository.enqueueSaleReceipt(
      saleId: 'x',
      change: 0,
      reprint: false,
    );

    // Assert
    expect(result, const Error<void, AppError>(refusal));
    verifyNever(
      () => local.insert(
        type: any(named: 'type'),
        saleId: any(named: 'saleId'),
        bytes: any(named: 'bytes'),
      ),
    );
  });

  test('every queue command reaches the table, and a failure comes back as '
      'it is', () async {
    // Arrange
    const failure = AppError.persistence(
      message: 'db',
      code: null,
      context: null,
    );
    const next = QueuedPrint(id: 3, attempts: 1, bytes: [1]);
    when(local.nextPending).thenAnswer((_) async => next);
    when(() => local.markPrinted(3)).thenAnswer((_) async {});
    when(() => local.markAttemptFailed(3, 'x')).thenAnswer((_) async {});
    when(local.retryFailed).thenAnswer((_) async {});
    when(() => local.discard(3)).thenAnswer((_) async {});
    when(local.tidyAtStart).thenThrow(failure);

    // Act & Assert
    expect(
      await repository.nextPending(),
      const Success<QueuedPrint?, AppError>(next),
    );
    const done = Success<void, AppError>(null);
    expect(await repository.markPrinted(3), done);
    expect(await repository.markAttemptFailed(3, 'x'), done);
    expect(await repository.retryFailed(), done);
    expect(await repository.discard(3), done);
    expect(
      await repository.tidyAtStart(),
      const Error<void, AppError>(failure),
    );
    verifyInOrder([
      local.nextPending,
      () => local.markPrinted(3),
      () => local.markAttemptFailed(3, 'x'),
      local.retryFailed,
      () => local.discard(3),
      local.tidyAtStart,
    ]);
  });

  test('ADR-0033: the unprinted list is deduplicated', () async {
    // Arrange
    final job = buildPrintJob();
    when(local.watchUnprinted).thenAnswer(
      (_) => Stream.fromIterable([
        [job],
        [job],
        [job, buildPrintJob(id: 2)],
      ]),
    );

    // Act & Assert
    expect(await repository.watchUnprinted().toList(), hasLength(2));
  });
}
