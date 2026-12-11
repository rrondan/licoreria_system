import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_status.dart';
import 'package:licoreria_system/features/printing/presentation/bloc/print_queue_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/printing_fixtures.dart';
import '../../../../support/printing_mocks.dart';

/// The queue on the dark bar — BR-91.
void main() {
  late MockPrintQueueRepository queue;

  final failed = buildPrintJob(
    status: PrintJobStatus.failed,
    attempts: 3,
    lastError: 'Sin papel',
  );
  final waiting = buildPrintJob(id: 2);
  final retrying = buildPrintJob(id: 3, attempts: 1);
  const dbError = AppError.persistence(
    message: 'db',
    code: null,
    context: null,
  );

  setUp(() => queue = MockPrintQueueRepository());

  PrintQueueBloc build() => PrintQueueBloc(queue);

  blocTest<PrintQueueBloc, PrintQueueState>(
    'should show the prints not printed yet',
    build: build,
    setUp: () =>
        when(queue.watchUnprinted)
            .thenAnswer((_) => Stream.value([failed, waiting])),
    act: (bloc) => bloc.add(const PrintQueueEvent.opened()),
    expect: () => [
      PrintQueueState.ready(jobs: [failed, waiting]),
    ],
  );

  blocTest<PrintQueueBloc, PrintQueueState>(
    'D6.4: a queue that cannot be read says so',
    build: build,
    setUp: () =>
        when(queue.watchUnprinted)
            .thenAnswer((_) => Stream.error(Exception('db'))),
    act: (bloc) => bloc.add(const PrintQueueEvent.opened()),
    expect: () => [const PrintQueueState.failed(PrintingStrings.queueNotRead)],
  );

  test('only the failed and the failing need her: one waiting its turn '
      'does not', () {
    final state = PrintQueueState.ready(jobs: [failed, waiting, retrying]);
    expect(state.needingAttention, [failed, retrying]);
  });

  blocTest<PrintQueueBloc, PrintQueueState>(
    '"Reintentar" puts the failed back in the queue',
    build: build,
    seed: () => PrintQueueState.ready(jobs: [failed]),
    setUp: () =>
        when(queue.retryFailed).thenAnswer((_) async => const Success(null)),
    act: (bloc) => bloc.add(const PrintQueueEvent.retryRequested()),
    expect: () => <PrintQueueState>[],
    verify: (_) => verify(queue.retryFailed).called(1),
  );

  blocTest<PrintQueueBloc, PrintQueueState>(
    '"Descartar" takes one print out, and a failure to says so',
    build: build,
    seed: () => PrintQueueState.ready(jobs: [failed]),
    setUp: () =>
        when(() => queue.discard(any()))
            .thenAnswer((_) async => const Error(dbError)),
    act: (bloc) => bloc.add(PrintQueueEvent.discardRequested(failed.id)),
    expect: () => [
      PrintQueueState.ready(
        jobs: [failed],
        errorMessage: PrintingStrings.queueNotUpdated,
      ),
    ],
    verify: (_) => verify(() => queue.discard(failed.id)).called(1),
  );
}
