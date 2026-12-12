import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/domain/usecases/close_cash_session_usecase.dart';
import 'package:licoreria_system/features/cash/domain/usecases/open_cash_session_usecase.dart';
import 'package:licoreria_system/features/cash/domain/usecases/record_cash_movement_usecase.dart';
import 'package:licoreria_system/features/cash/presentation/bloc/cash_session_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/cash_fixtures.dart';
import '../../../../support/cash_mocks.dart';
import '../../../../support/printing_mocks.dart';

void main() {
  late MockCashRepository repository;
  late MockOpenCashSessionUseCase openSession;
  late MockRecordCashMovementUseCase recordMovement;
  late MockCloseCashSessionUseCase closeSession;
  late MockReceiptPrinting printing;

  const ready = CashSessionState.ready(session: null);
  final open = buildOpenSession();

  setUp(() {
    repository = MockCashRepository();
    openSession = MockOpenCashSessionUseCase();
    recordMovement = MockRecordCashMovementUseCase();
    closeSession = MockCloseCashSessionUseCase();
    printing = MockReceiptPrinting();
    when(() => repository.watchHasClosedSession())
        .thenAnswer((_) => const Stream.empty());
  });

  CashSessionBloc build() => CashSessionBloc(
    repository,
    openSession,
    recordMovement,
    closeSession,
    printing,
    reprintPause: const Duration(milliseconds: 60),
  );

  blocTest<CashSessionBloc, CashSessionState>(
    'should show what the stream brings: no session, then the open one',
    build: build,
    setUp: () =>
        when(() => repository.watchOpenSession())
            .thenAnswer((_) => Stream.fromIterable([null, open])),
    act: (bloc) => bloc.add(const CashSessionEvent.opened()),
    expect: () => [ready, CashSessionState.ready(session: open)],
  );

  blocTest<CashSessionBloc, CashSessionState>(
    'should show a failed read rather than an empty drawer',
    build: build,
    setUp: () =>
        when(() => repository.watchOpenSession())
            .thenAnswer((_) => Stream.error(Exception('disk'))),
    act: (bloc) => bloc.add(const CashSessionEvent.opened()),
    expect: () => [const CashSessionState.failed(CashStrings.loadFailed)],
  );

  blocTest<CashSessionBloc, CashSessionState>(
    'should confirm the opening; the session itself comes from the stream',
    build: build,
    seed: () => ready,
    setUp: () =>
        when(() => openSession(const OpenCashSessionParams(openingFloat: 5000)))
            .thenAnswer((_) async => Success(buildCashSession())),
    act: (bloc) => bloc.add(const CashSessionEvent.openingSubmitted(5000)),
    expect: () => [
      const CashSessionState.ready(session: null, isSaving: true),
      const CashSessionState.ready(
        session: null,
        notice: CashStrings.sessionOpened,
      ),
    ],
  );

  blocTest<CashSessionBloc, CashSessionState>(
    'should show the refusal of a second session (BR-70)',
    build: build,
    seed: () => ready,
    setUp: () =>
        when(() => openSession(const OpenCashSessionParams(openingFloat: 5000)))
            .thenAnswer(
              (_) async => const Error(
                AppError.business(
                  message: CashStrings.sessionAlreadyOpen,
                  code: 'BR-70',
                  context: 'openSession',
                ),
              ),
            ),
    act: (bloc) => bloc.add(const CashSessionEvent.openingSubmitted(5000)),
    expect: () => [
      const CashSessionState.ready(session: null, isSaving: true),
      const CashSessionState.ready(
        session: null,
        errorMessage: CashStrings.sessionAlreadyOpen,
      ),
    ],
  );

  blocTest<CashSessionBloc, CashSessionState>(
    'should hand a withdrawal with her overdraw confirmation to the use case',
    build: build,
    seed: () => CashSessionState.ready(session: open),
    setUp: () => when(
      () => recordMovement(
        const RecordCashMovementParams(
          type: CashMovementType.withdrawal,
          amount: 9000,
          reason: 'Pago',
          allowOverdraw: true,
        ),
      ),
    ).thenAnswer((_) async => Success(buildCashMovement())),
    act: (bloc) => bloc.add(
      const CashSessionEvent.movementSubmitted(
        type: CashMovementType.withdrawal,
        amount: 9000,
        reason: 'Pago',
        allowOverdraw: true,
      ),
    ),
    expect: () => [
      CashSessionState.ready(session: open, isSaving: true),
      CashSessionState.ready(
        session: open,
        notice: CashStrings.movementRecorded,
      ),
    ],
  );

  blocTest<CashSessionBloc, CashSessionState>(
    'should hand the count and the note to the close',
    build: build,
    seed: () => CashSessionState.ready(session: open),
    setUp: () => when(
      () => closeSession(
        const CloseCashSessionParams(countedAmount: 4950, notes: 'Nota'),
      ),
    ).thenAnswer((_) async => Success(buildCashSession())),
    act: (bloc) => bloc.add(
      const CashSessionEvent.closingSubmitted(
        countedAmount: 4950,
        notes: 'Nota',
      ),
    ),
    expect: () => [
      CashSessionState.ready(session: open, isSaving: true),
      CashSessionState.ready(
        session: open,
        notice: CashStrings.sessionClosedNotice,
      ),
    ],
  );

  blocTest<CashSessionBloc, CashSessionState>(
    'a read that fails while it saves does not make the command look refused',
    build: build,
    seed: () => ready,
    setUp: () =>
        when(() => openSession(const OpenCashSessionParams(openingFloat: 5000)))
            .thenAnswer((_) async {
              await Future<void>.delayed(const Duration(milliseconds: 10));
              return Success(buildCashSession());
            }),
    act: (bloc) async {
      bloc.add(const CashSessionEvent.openingSubmitted(5000));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const CashSessionEvent.loadFailed());
      await Future<void>.delayed(const Duration(milliseconds: 20));
    },
    verify: (bloc) => expect(
      bloc.state,
      const CashSessionState.ready(
        session: null,
        notice: CashStrings.sessionOpened,
      ),
    ),
  );

  blocTest<CashSessionBloc, CashSessionState>(
    'should ignore a second command while the first is saving',
    build: build,
    seed: () => const CashSessionState.ready(session: null, isSaving: true),
    act: (bloc) => bloc.add(const CashSessionEvent.openingSubmitted(5000)),
    expect: () => <CashSessionState>[],
    verify: (_) => verifyZeroInteractions(openSession),
  );

  group('the latest close again — BR-74', () {
    const printable = CashSessionReady(session: null, hasClosedSession: true);

    blocTest<CashSessionBloc, CashSessionState>(
      'should know there is one, though the answer came before the session',
      build: build,
      setUp: () {
        when(() => repository.watchOpenSession()).thenAnswer(
          (_) => Stream.fromFuture(
            Future.delayed(const Duration(milliseconds: 10), () => null),
          ),
        );
        when(() => repository.watchHasClosedSession())
            .thenAnswer((_) => Stream.value(true));
      },
      act: (bloc) => bloc.add(const CashSessionEvent.opened()),
      wait: const Duration(milliseconds: 50),
      expect: () => [printable],
    );

    blocTest<CashSessionBloc, CashSessionState>(
      'should know of the first one once it is closed',
      build: build,
      seed: () => ready,
      act: (bloc) =>
          bloc.add(const CashSessionEvent.closedSessionChecked(exists: true)),
      expect: () => [printable],
    );

    blocTest<CashSessionBloc, CashSessionState>(
      'should queue it once for a double click, the second press coming '
      'after the first was queued',
      build: build,
      seed: () => printable,
      setUp: () =>
          when(() => printing.reprintLastClose())
              .thenAnswer((_) async => const Success(null)),
      act: (bloc) async {
        bloc
          ..add(const CashSessionEvent.closeReprintRequested())
          ..add(const CashSessionEvent.closeReprintRequested());
        await pumpEventQueue();
        bloc.add(const CashSessionEvent.closeReprintRequested());
      },
      wait: const Duration(milliseconds: 200),
      expect: () => [
        printable.copyWith(isReprinting: true),
        printable.copyWith(
          isReprinting: true,
          notice: CashStrings.closeReprintQueued,
        ),
        printable.copyWith(notice: CashStrings.closeReprintQueued),
      ],
      verify: (_) => verify(() => printing.reprintLastClose()).called(1),
    );

    blocTest<CashSessionBloc, CashSessionState>(
      'should say why it could not be queued',
      build: build,
      seed: () => printable,
      setUp: () => when(() => printing.reprintLastClose()).thenAnswer(
        (_) async => const Error(
          AppError.persistence(message: 'db', code: null, context: null),
        ),
      ),
      act: (bloc) => bloc.add(const CashSessionEvent.closeReprintRequested()),
      expect: () => [
        printable.copyWith(isReprinting: true),
        printable.copyWith(errorMessage: 'db'),
      ],
    );
  });

  test('should stop listening when closed', () async {
    // Arrange
    final controller = StreamController<Never>();
    final closes = StreamController<bool>();
    when(() => repository.watchHasClosedSession())
        .thenAnswer((_) => closes.stream);
    when(() => repository.watchOpenSession())
        .thenAnswer((_) => controller.stream);
    final bloc = build()..add(const CashSessionEvent.opened());
    await pumpEventQueue();

    // Act
    await bloc.close();

    // Assert
    expect(controller.hasListener, isFalse);
    expect(closes.hasListener, isFalse);
    await controller.close();
    await closes.close();
  });
}
