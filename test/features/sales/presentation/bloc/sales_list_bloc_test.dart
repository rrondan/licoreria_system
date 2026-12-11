import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_status.dart';
import 'package:licoreria_system/features/sales/domain/entities/selling_status.dart';
import 'package:licoreria_system/features/sales/domain/entities/session_sales.dart';
import 'package:licoreria_system/features/sales/domain/usecases/void_sale_usecase.dart';
import 'package:licoreria_system/features/sales/presentation/bloc/sales_list_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/sales_fixtures.dart';
import '../../../../support/sales_mocks.dart';
import '../../../../support/user_fixtures.dart';

void main() {
  late MockSalesRepository repository;
  late MockVoidSaleUseCase voidSale;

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
    sellingStatus: const SellingStatus.open(),
  );

  setUpAll(
    () => registerFallbackValue(
      VoidSaleParams(sale: buildSale(), reason: '', allowOverdraw: false),
    ),
  );

  setUp(() {
    repository = MockSalesRepository();
    voidSale = MockVoidSaleUseCase();
    when(repository.watchSessionSales).thenAnswer((_) => Stream.value(listed));
    when(repository.watchSellingStatus)
        .thenAnswer((_) => Stream.value(const SellingStatus.open()));
  });

  SalesListBloc build([CurrentUser? user]) =>
      SalesListBloc(repository, voidSale, user ?? signedInAdmin());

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

  group('whyCannotVoid — BR-110', () {
    test('the administrator may void any sale', () {
      final bloc = build()..emit(ready);
      expect(bloc.whyCannotVoid(twelfth), isNull);
      expect(bloc.whyCannotVoid(first), isNull);
    });

    test('the assistant may void only her own', () {
      final bloc = build(signedInAssistant())..emit(ready);
      expect(bloc.whyCannotVoid(twelfth), isNull);
      expect(bloc.whyCannotVoid(first), SalesStrings.cannotVoidOthers);
    });

    test('BR-76: nobody voids in a session of an earlier day', () {
      final bloc = build()
        ..emit(
          ready.copyWith(
            sellingStatus: SellingStatus.earlierDaySession(
              businessDay: DateTime(2026, 12, 9),
              daysBehind: 1,
            ),
          ),
        );
      expect(bloc.whyCannotVoid(first), SalesStrings.cannotVoidEarlierDay);
    });

    test('a voided sale has nothing to explain', () {
      final bloc = build(signedInAssistant())..emit(ready);
      expect(bloc.whyCannotVoid(buildSale(status: SaleStatus.voided)), isNull);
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
          VoidSaleParams(
            sale: twelfth,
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
  });

  blocTest<SalesListBloc, SalesListState>(
    'messageDismissed clears the notice and the error',
    build: build,
    seed: () => ready.copyWith(notice: 'a', errorMessage: 'b'),
    act: (bloc) => bloc.add(const SalesListEvent.messageDismissed()),
    expect: () => [ready],
  );
}
