import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/cash/selling_status.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_status.dart';
import 'package:licoreria_system/features/sales/domain/entities/session_sales.dart';
import 'package:licoreria_system/features/sales/domain/usecases/save_boleta_usecase.dart';
import 'package:licoreria_system/features/sales/domain/usecases/void_sale_usecase.dart';
import 'package:licoreria_system/features/sales/presentation/bloc/sales_list_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/boleta_fixtures.dart';
import '../../../../support/printing_mocks.dart';
import '../../../../support/sales_fixtures.dart';
import '../../../../support/sales_mocks.dart';
import '../../../../support/user_fixtures.dart';

void main() {
  late MockSalesRepository repository;
  late MockVoidSaleUseCase voidSale;
  late MockSaveBoletaUseCase saveBoleta;
  late MockReceiptPrinting printing;

  final third = buildSale(id: 'sale-3', receiptNumber: 3);
  final twelfth = buildSale(
    id: 'sale-12',
    receiptNumber: 12,
    userId: 'user-assistant',
    userName: 'Luis',
  );
  final first = buildSale();
  final listed = SessionSales(
    sales: [twelfth, third, first],
    expectedCash: 14600,
  );
  final ready = SalesListReady(
    sessionSales: listed,
    userId: 'user-admin',
    mayVoidOthers: true,
    sellingStatus: const SellingStatus.open(),
  );
  final assistantsView = ready.copyWith(
    userId: 'user-assistant',
    mayVoidOthers: false,
  );

  setUpAll(() {
    registerFallbackValue(
      const VoidSaleParams(saleId: '', reason: '', allowOverdraw: false),
    );
    registerFallbackValue(const SaveBoletaParams(saleId: '', boleta: null));
  });

  setUp(() {
    repository = MockSalesRepository();
    voidSale = MockVoidSaleUseCase();
    saveBoleta = MockSaveBoletaUseCase();
    printing = MockReceiptPrinting();
    when(repository.watchSessionSales).thenAnswer((_) => Stream.value(listed));
    when(repository.watchSellingStatus)
        .thenAnswer((_) => Stream.value(const SellingStatus.open()));
  });

  SalesListBloc build([CurrentUser? user]) => SalesListBloc(
    repository,
    voidSale,
    saveBoleta,
    user ?? signedInAdmin(),
    printing,
    reprintPause: const Duration(milliseconds: 60),
  );

  group('started', () {
    blocTest<SalesListBloc, SalesListState>(
      'should show the session\'s sales and its status',
      build: build,
      act: (bloc) => bloc.add(const SalesListEvent.started()),
      verify: (bloc) {
        expect(bloc.state, ready);
        expect((bloc.state as SalesListReady).selected, twelfth);
      },
    );

    blocTest<SalesListBloc, SalesListState>(
      'should say there is no session rather than an empty list',
      build: build,
      setUp: () =>
          when(repository.watchSessionSales)
              .thenAnswer((_) => Stream.value(null)),
      act: (bloc) => bloc.add(const SalesListEvent.started()),
      verify: (bloc) =>
          expect((bloc.state as SalesListReady).sessionSales, isNull),
    );

    blocTest<SalesListBloc, SalesListState>(
      'should show a failed read rather than an empty list',
      build: build,
      setUp: () =>
          when(repository.watchSessionSales)
              .thenAnswer((_) => Stream.error(Exception('disk'))),
      act: (bloc) => bloc.add(const SalesListEvent.started()),
      expect: () => [const SalesListState.failed(SalesStrings.loadFailed)],
    );

    final lateSales = StreamController<SessionSales?>.broadcast();
    tearDownAll(lateSales.close);

    blocTest<SalesListBloc, SalesListState>(
      'PR #11 review, 2: a status read before the sales arrive is kept',
      build: build,
      setUp: () {
        when(repository.watchSessionSales).thenAnswer((_) => lateSales.stream);
        when(repository.watchSellingStatus).thenAnswer(
          (_) => Stream.value(
            SellingStatus.earlierDaySession(
              businessDay: DateTime(2026, 12, 9),
              daysBehind: 1,
            ),
          ),
        );
      },
      act: (bloc) async {
        bloc.add(const SalesListEvent.started());
        // The status is read and handled while the state is still loading;
        // only then do the sales come.
        await pumpEventQueue();
        expect(bloc.state, const SalesListState.loading());
        lateSales.add(listed);
      },
      verify: (bloc) {
        final state = bloc.state as SalesListReady;
        expect(state.sellingStatus, isA<SellingEarlierDaySession>());
        expect(state.whyCannotVoid(first), SalesStrings.cannotVoidEarlierDay);
      },
    );
  });

  group('finding a sale — F7 step 1', () {
    blocTest<SalesListBloc, SalesListState>(
      'should keep the sales whose number holds what she typed',
      build: build,
      seed: () => ready,
      act: (bloc) => bloc.add(const SalesListEvent.queryChanged('1')),
      verify: (bloc) {
        final state = bloc.state as SalesListReady;
        expect(state.visibleSales, [twelfth, first]);
        expect(state.selected, twelfth);
      },
    );

    blocTest<SalesListBloc, SalesListState>(
      '↓ and ↑ move through the list and stop at its ends',
      build: build,
      seed: () => ready,
      act: (bloc) => bloc
        ..add(const SalesListEvent.selectionMoved(1))
        ..add(const SalesListEvent.selectionMoved(1))
        ..add(const SalesListEvent.selectionMoved(1)),
      verify: (bloc) => expect((bloc.state as SalesListReady).selected, first),
    );

    blocTest<SalesListBloc, SalesListState>(
      'a click picks the sale',
      build: build,
      seed: () => ready,
      act: (bloc) => bloc.add(const SalesListEvent.saleSelected('sale-3')),
      verify: (bloc) => expect((bloc.state as SalesListReady).selected, third),
    );
  });

  group('whyCannotVoid — BR-110, from the state (PR #11 review, 9)', () {
    blocTest<SalesListBloc, SalesListState>(
      'the assistant\'s view carries who she is and that she may not void '
      'others\' sales',
      build: () => build(signedInAssistant()),
      act: (bloc) => bloc.add(const SalesListEvent.started()),
      verify: (bloc) => expect(bloc.state, assistantsView),
    );

    test('the administrator may void any sale', () {
      expect(ready.whyCannotVoid(twelfth), isNull);
      expect(ready.whyCannotVoid(first), isNull);
    });

    test('the assistant may void only her own', () {
      expect(assistantsView.whyCannotVoid(twelfth), isNull);
      expect(
        assistantsView.whyCannotVoid(first),
        SalesStrings.cannotVoidOthers,
      );
    });

    test('nobody signed in voids nothing', () {
      expect(
        ready.copyWith(userId: null).whyCannotVoid(first),
        SalesStrings.cannotVoidOthers,
      );
    });

    test('BR-76: nobody voids in a session of an earlier day', () {
      final earlier = ready.copyWith(
        sellingStatus: SellingStatus.earlierDaySession(
          businessDay: DateTime(2026, 12, 9),
          daysBehind: 1,
        ),
      );
      expect(earlier.whyCannotVoid(first), SalesStrings.cannotVoidEarlierDay);
    });

    test('BR-76: the text says it can no longer be voided, not to close', () {
      // Closing the session does not help: its sales are not voided either.
      expect(
        SalesStrings.cannotVoidEarlierDay.toLowerCase(),
        isNot(contains('ciérrala')),
      );
      expect(SalesStrings.cannotVoidEarlierDay, contains('ya no se puede'));
    });

    test('BR-24: a sale with a part on the tab can be voided', () {
      final onTab = buildSale(
        payments: const [
          SalePayment(method: PaymentMethod.cash, amount: 2000),
          SalePayment(method: PaymentMethod.tab, amount: 1200),
        ],
      );
      expect(ready.whyCannotVoid(onTab), isNull);
    });

    test('a voided sale has nothing to explain', () {
      expect(
        assistantsView.whyCannotVoid(buildSale(status: SaleStatus.voided)),
        isNull,
      );
    });
  });

  group('voidSubmitted — BR-24', () {
    blocTest<SalesListBloc, SalesListState>(
      'should void through the use case and say so',
      build: build,
      seed: () => ready,
      setUp: () =>
          when(() => voidSale(any()))
              .thenAnswer((_) async => const Success(null)),
      act: (bloc) => bloc.add(
        SalesListEvent.voidSubmitted(
          sale: twelfth,
          reason: 'Se equivocó',
          allowOverdraw: true,
        ),
      ),
      expect: () => [
        ready.copyWith(isVoiding: true),
        ready.copyWith(notice: 'Venta N° 12 anulada.'),
      ],
      verify: (_) => verify(
        () => voidSale(
          const VoidSaleParams(
            saleId: 'sale-12',
            reason: 'Se equivocó',
            allowOverdraw: true,
          ),
        ),
      ).called(1),
    );

    blocTest<SalesListBloc, SalesListState>(
      'should show a refusal',
      build: build,
      seed: () => ready,
      setUp: () => when(() => voidSale(any())).thenAnswer(
        (_) async => const Error(
          AppError.business(
            message: 'No se puede',
            code: 'BR-110',
            context: 'test',
          ),
        ),
      ),
      act: (bloc) => bloc.add(
        SalesListEvent.voidSubmitted(
          sale: first,
          reason: 'x',
          allowOverdraw: false,
        ),
      ),
      expect: () => [
        ready.copyWith(isVoiding: true),
        ready.copyWith(errorMessage: 'No se puede'),
      ],
      verify: (_) => verifyNever(repository.watchSellingStatus),
    );

    blocTest<SalesListBloc, SalesListState>(
      'BR-76: a refusal for the session reads the status again',
      build: build,
      seed: () => ready,
      setUp: () => when(() => voidSale(any())).thenAnswer(
        (_) async => const Error(
          AppError.business(
            message: 'Caja de ayer',
            code: 'BR-76',
            context: 'test',
          ),
        ),
      ),
      act: (bloc) => bloc.add(
        SalesListEvent.voidSubmitted(
          sale: first,
          reason: 'x',
          allowOverdraw: false,
        ),
      ),
      verify: (_) => verify(repository.watchSellingStatus).called(1),
    );

    blocTest<SalesListBloc, SalesListState>(
      'PR #11 review, 5: a BR-77 refusal asks for the dialog again, with '
      'her reason, instead of an error',
      build: build,
      seed: () => ready,
      setUp: () => when(() => voidSale(any())).thenAnswer(
        (_) async => const Error(
          AppError.business(
            message: 'Hay menos efectivo',
            code: 'BR-77',
            context: 'test',
          ),
        ),
      ),
      act: (bloc) => bloc.add(
        SalesListEvent.voidSubmitted(
          sale: first,
          reason: 'Cobro duplicado',
          allowOverdraw: false,
        ),
      ),
      expect: () => [
        ready.copyWith(isVoiding: true),
        ready.copyWith(overdrawRetry: (sale: first, reason: 'Cobro duplicado')),
      ],
    );

    blocTest<SalesListBloc, SalesListState>(
      'overdrawRetryShown takes the request, so the dialog opens once',
      build: build,
      seed: () => ready.copyWith(overdrawRetry: (sale: first, reason: 'x')),
      act: (bloc) => bloc.add(const SalesListEvent.overdrawRetryShown()),
      expect: () => [ready],
    );
  });

  blocTest<SalesListBloc, SalesListState>(
    'messageDismissed clears the notice and the error',
    build: build,
    seed: () => ready.copyWith(notice: 'a', errorMessage: 'b'),
    act: (bloc) => bloc.add(const SalesListEvent.messageDismissed()),
    expect: () => [ready],
  );

  group('reprintRequested — ADR-0027', () {
    blocTest<SalesListBloc, SalesListState>(
      'queues the receipt again and says so',
      build: build,
      seed: () => ready.copyWith(errorMessage: 'old'),
      setUp: () =>
          when(() => printing.reprintSale(any()))
              .thenAnswer((_) async => const Success(null)),
      act: (bloc) => bloc.add(SalesListEvent.reprintRequested(twelfth)),
      wait: const Duration(milliseconds: 200),
      expect: () => [
        ready.copyWith(errorMessage: 'old', isReprinting: true),
        ready.copyWith(
          isReprinting: true,
          notice: AppStrings.replace(SalesStrings.reprintQueued, {
            'number': '12',
          }),
        ),
        ready.copyWith(
          notice: AppStrings.replace(SalesStrings.reprintQueued, {
            'number': '12',
          }),
        ),
      ],
      verify: (_) => verify(() => printing.reprintSale('sale-12')).called(1),
    );

    blocTest<SalesListBloc, SalesListState>(
      'a receipt that could not be queued says why',
      build: build,
      seed: () => ready,
      setUp: () => when(() => printing.reprintSale(any())).thenAnswer(
        (_) async => const Error(
          AppError.persistence(message: 'no', code: null, context: null),
        ),
      ),
      act: (bloc) => bloc.add(SalesListEvent.reprintRequested(first)),
      expect: () => [
        ready.copyWith(isReprinting: true),
        ready.copyWith(errorMessage: 'no'),
      ],
    );

    blocTest<SalesListBloc, SalesListState>(
      'a double click queues it once, the second press coming after the '
      'first was queued (PR #13 review)',
      build: build,
      seed: () => ready,
      setUp: () =>
          when(() => printing.reprintSale(any()))
              .thenAnswer((_) async => const Success(null)),
      act: (bloc) async {
        bloc
          ..add(SalesListEvent.reprintRequested(twelfth))
          ..add(SalesListEvent.reprintRequested(twelfth));
        await pumpEventQueue();
        bloc.add(SalesListEvent.reprintRequested(twelfth));
      },
      wait: const Duration(milliseconds: 200),
      verify: (_) => verify(() => printing.reprintSale('sale-12')).called(1),
    );
  });

  group('Boleta — BR-41', () {
    blocTest<SalesListBloc, SalesListState>(
      'keeps the book it reads, even before the sales arrive',
      build: build,
      setUp: () =>
          when(repository.watchBoletaBook)
              .thenAnswer((_) => Stream.value(testBoletaBook)),
      act: (bloc) => bloc.add(const SalesListEvent.started()),
      verify: (bloc) =>
          expect((bloc.state as SalesListReady).boletaBook, testBoletaBook),
    );

    blocTest<SalesListBloc, SalesListState>(
      'records it and says so; a double click sends it once',
      build: build,
      seed: () => ready,
      setUp: () => when(() => saveBoleta(any())).thenAnswer((_) async {
        await pumpEventQueue();
        return const Success(null);
      }),
      act: (bloc) => bloc
        ..add(SalesListEvent.boletaSubmitted(sale: third, boleta: testBoleta))
        ..add(SalesListEvent.boletaSubmitted(sale: third, boleta: testBoleta)),
      wait: const Duration(milliseconds: 50),
      expect: () => [
        ready.copyWith(isSavingBoleta: true),
        ready.copyWith(notice: 'Boleta 001-000046 anotada en la venta N° 3.'),
      ],
      verify: (_) => verify(
        () => saveBoleta(
          const SaveBoletaParams(saleId: 'sale-3', boleta: testBoleta),
        ),
      ).called(1),
    );

    blocTest<SalesListBloc, SalesListState>(
      'a read that fails while it saves does not make the recorded Boleta '
      'look refused',
      build: build,
      seed: () => ready,
      setUp: () => when(() => saveBoleta(any())).thenAnswer((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return const Success(null);
      }),
      act: (bloc) async {
        bloc.add(
          SalesListEvent.boletaSubmitted(sale: third, boleta: testBoleta),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(const SalesListEvent.loadFailed());
        await Future<void>.delayed(const Duration(milliseconds: 20));
      },
      verify: (bloc) => expect(
        bloc.state,
        ready.copyWith(notice: 'Boleta 001-000046 anotada en la venta N° 3.'),
      ),
    );

    blocTest<SalesListBloc, SalesListState>(
      'says the sale was left without one',
      build: build,
      seed: () => ready,
      setUp: () =>
          when(() => saveBoleta(any()))
              .thenAnswer((_) async => const Success(null)),
      act: (bloc) =>
          bloc.add(SalesListEvent.boletaSubmitted(sale: third, boleta: null)),
      expect: () => [
        ready.copyWith(isSavingBoleta: true),
        ready.copyWith(notice: 'La venta N° 3 quedó sin boleta.'),
      ],
    );

    blocTest<SalesListBloc, SalesListState>(
      'shows why it was refused',
      build: build,
      seed: () => ready,
      setUp: () => when(() => saveBoleta(any())).thenAnswer(
        (_) async => const Error(
          AppError.business(message: 'no', code: 'BR-41', context: null),
        ),
      ),
      act: (bloc) => bloc.add(
        SalesListEvent.boletaSubmitted(sale: third, boleta: testBoleta),
      ),
      expect: () => [
        ready.copyWith(isSavingBoleta: true),
        ready.copyWith(errorMessage: 'no'),
      ],
    );
  });
}
