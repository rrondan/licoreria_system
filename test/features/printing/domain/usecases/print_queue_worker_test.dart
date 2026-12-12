import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_status.dart';
import 'package:licoreria_system/features/printing/domain/usecases/print_queue_worker.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/printing_fixtures.dart';
import '../../../../support/printing_mocks.dart';

/// Draining the queue — ADR-0027 step 5, retries decided 2026-12-11.
void main() {
  late MockPrintQueueRepository queue;
  late MockPrinterRepository printer;
  late StreamController<List<PrintJob>> unprinted;
  late List<QueuedPrint?> pending;
  late PrintQueueWorker worker;

  const paperOut = AppError.hardware(
    message: 'La impresora no tiene papel.',
    code: 'printer-status',
    context: null,
  );

  setUp(() {
    queue = MockPrintQueueRepository();
    printer = MockPrinterRepository();
    unprinted = StreamController<List<PrintJob>>.broadcast();
    pending = [];
    when(queue.purgePrinted).thenAnswer((_) async => const Success(null));
    when(queue.watchUnprinted).thenAnswer((_) => unprinted.stream);
    // The queue as a list the test fills: each read takes the first.
    when(
      queue.nextPending,
    ).thenAnswer((_) async => Success(pending.isEmpty ? null : pending.first));
    when(() => queue.markPrinted(any())).thenAnswer((invocation) async {
      pending.removeAt(0);
      return const Success(null);
    });
    when(() => queue.markAttemptFailed(any(), any())).thenAnswer((
      invocation,
    ) async {
      final failed = pending.removeAt(0)!;
      final attempts = failed.attempts + 1;
      if (attempts < PrintJob.maxAutomaticAttempts) {
        pending.insert(
          0,
          QueuedPrint(id: failed.id, attempts: attempts, bytes: failed.bytes),
        );
      }
      return const Success(null);
    });
    worker = PrintQueueWorker(queue, printer, retryDelay: Duration.zero);
  });

  tearDown(() async {
    await worker.stop();
    await unprinted.close();
  });

  test('start should clear what was printed before watching', () async {
    // Act
    await worker.start();

    // Assert
    verifyInOrder([queue.purgePrinted, queue.watchUnprinted]);
  });

  test('should send every pending print, oldest first, and mark it '
      'printed', () async {
    // Arrange
    pending.addAll(const [
      QueuedPrint(id: 1, attempts: 0, bytes: [1]),
      QueuedPrint(id: 2, attempts: 0, bytes: [2]),
    ]);
    when(() => printer.send(any()))
        .thenAnswer((_) async => const Success(null));

    // Act
    await worker.drain();

    // Assert
    verifyInOrder([
      () => printer.send(const [1]),
      () => queue.markPrinted(1),
      () => printer.send(const [2]),
      () => queue.markPrinted(2),
    ]);
    expect(pending, isEmpty);
  });

  test('a pending print in the queue should start the drain', () async {
    // Arrange
    pending.add(const QueuedPrint(id: 1, attempts: 0, bytes: [1]));
    when(() => printer.send(any()))
        .thenAnswer((_) async => const Success(null));
    await worker.start();

    // Act
    unprinted.add([buildPrintJob(id: 1)]);
    await pumpEventQueue();

    // Assert
    verify(() => queue.markPrinted(1)).called(1);
  });

  test('a queue holding only failed prints should not send anything', () async {
    // Arrange
    await worker.start();

    // Act
    unprinted.add([buildPrintJob(status: PrintJobStatus.failed, attempts: 3)]);
    await pumpEventQueue();

    // Assert
    verifyNever(() => printer.send(any()));
  });

  test('BR-90: should try three times, then leave it failed for her', () async {
    // Arrange
    pending.add(const QueuedPrint(id: 1, attempts: 0, bytes: [1]));
    when(() => printer.send(any()))
        .thenAnswer((_) async => const Error(paperOut));

    // Act
    await worker.drain();

    // Assert
    verify(() => printer.send(const [1])).called(3);
    verify(() => queue.markAttemptFailed(1, paperOut.message)).called(3);
    expect(pending, isEmpty);
  });

  test('a retry that works on the second attempt is printed once', () async {
    // Arrange
    pending.add(const QueuedPrint(id: 1, attempts: 0, bytes: [1]));
    var calls = 0;
    when(() => printer.send(any())).thenAnswer(
      (_) async => ++calls == 1 ? const Error(paperOut) : const Success(null),
    );

    // Act
    await worker.drain();

    // Assert
    verify(() => queue.markAttemptFailed(1, any())).called(1);
    verify(() => queue.markPrinted(1)).called(1);
  });

  test('should wait the retry delay before trying a print again', () async {
    // Arrange
    worker = PrintQueueWorker(
      queue,
      printer,
      retryDelay: const Duration(milliseconds: 50),
    );
    pending.add(const QueuedPrint(id: 1, attempts: 1, bytes: [1]));
    when(() => printer.send(any()))
        .thenAnswer((_) async => const Success(null));

    // Act
    final drained = worker.drain();
    await pumpEventQueue();

    // Assert
    verifyNever(() => printer.send(any()));
    await drained;
    verify(() => printer.send(const [1])).called(1);
  });

  test(
    'a print the queue could not mark printed is not printed again',
    () async {
      // Arrange
      pending.add(const QueuedPrint(id: 1, attempts: 0, bytes: [1]));
      when(() => printer.send(any()))
          .thenAnswer((_) async => const Success(null));
      when(() => queue.markPrinted(any())).thenAnswer(
        (_) async => const Error(
          AppError.persistence(message: 'db', code: null, context: null),
        ),
      );

      // Act
      await worker.drain();

      // Assert
      verify(() => printer.send(const [1])).called(1);
    },
  );

  test('a queue that cannot be read stops the drain', () async {
    // Arrange
    when(queue.nextPending).thenAnswer(
      (_) async => const Error(
        AppError.persistence(message: 'db', code: null, context: null),
      ),
    );

    // Act
    await worker.drain();

    // Assert
    verifyNever(() => printer.send(any()));
  });

  test('a drain asked for while one runs should look once more when it '
      'ends', () async {
    // Arrange
    final sending = Completer<Result<void, AppError>>();
    pending.add(const QueuedPrint(id: 1, attempts: 0, bytes: [1]));
    when(() => printer.send(const [1])).thenAnswer((_) => sending.future);
    when(() => printer.send(const [2]))
        .thenAnswer((_) async => const Success(null));

    // Act
    final first = worker.drain();
    await pumpEventQueue();
    pending.add(const QueuedPrint(id: 2, attempts: 0, bytes: [2]));
    await worker.drain();
    sending.complete(const Success(null));
    await first;

    // Assert
    verify(() => queue.markPrinted(2)).called(1);
  });
}
