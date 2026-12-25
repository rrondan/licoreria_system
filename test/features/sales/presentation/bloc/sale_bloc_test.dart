import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/cash/selling_status.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/license/license_status.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/tab/tab_customer.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart_line.dart';
import 'package:licoreria_system/features/sales/domain/entities/recorded_sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/usecases/record_sale_usecase.dart';
import 'package:licoreria_system/features/sales/presentation/bloc/sale_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/license_mocks.dart';
import '../../../../support/sales_fixtures.dart';
import '../../../../support/sales_mocks.dart';

void main() {
  late MockSalesRepository repository;
  late MockRecordSaleUseCase recordSale;
  late FakeLicensing licensing;

  final catalog = [pilsenBottle(), pilsenCrate(), rum()];
  final ready = SaleReady(
    catalog: catalog,
    sellingStatus: const SellingStatus.open(),
    license: LicenseStatus.active(until: DateTime(2030)),
  );
  const recorded = RecordedSale(
    id: 'sale-1',
    receiptNumber: 12,
    total: 3200,
    occurredAt: 1,
  );
  const cashPayment = [SalePayment(method: PaymentMethod.cash, amount: 3200)];

  setUpAll(
    () => registerFallbackValue(
      const RecordSaleParams(change: 0, cart: Cart(), payments: []),
    ),
  );

  setUp(() {
    repository = MockSalesRepository();
    recordSale = MockRecordSaleUseCase();
    licensing = FakeLicensing();
  });

  SaleBloc build() => SaleBloc(repository, recordSale, licensing);

  group('started', () {
    blocTest<SaleBloc, SaleState>(
      'should show the catalog and the session the streams bring',
      build: build,
      setUp: () {
        when(repository.watchSellablePackagings)
            .thenAnswer((_) => Stream.value(catalog));
        when(repository.watchSellingStatus)
            .thenAnswer((_) => Stream.value(const SellingStatus.open()));
      },
      act: (bloc) => bloc.add(const SaleEvent.started()),
      verify: (bloc) => expect(bloc.state, ready),
    );

    blocTest<SaleBloc, SaleState>(
      'should show a failed read rather than an empty counter',
      build: build,
      setUp: () {
        when(repository.watchSellablePackagings)
            .thenAnswer((_) => Stream.error(Exception('disk')));
        when(repository.watchSellingStatus)
            .thenAnswer((_) => const Stream.empty());
      },
      act: (bloc) => bloc.add(const SaleEvent.started()),
      expect: () => [const SaleState.failed(SalesStrings.loadFailed)],
    );
  });

  group('BR-128: the license', () {
    test('checkout needs one that sells, and none is known at first', () {
      final cart = ready.copyWith(cart: cartOf([(rum(), 1)]));
      final until = DateTime(2027, 3, 26);
      final today = DateTime(2027, 4, 20);

      for (final (license, isOn) in [
        (null, false),
        (const LicenseStatus.none(), false),
        (const LicenseStatus.unreadable(), false),
        (LicenseStatus.clockBehind(now: today), false),
        (LicenseStatus.expired(until: until, now: today), false),
        (const LicenseStatus.notRequired(), true),
        (LicenseStatus.active(until: until), true),
        (LicenseStatus.expiring(until: until, isLastDay: true), true),
        (LicenseStatus.grace(until: until), true),
      ]) {
        expect(
          cart.copyWith(license: license).canCheckout,
          isOn,
          reason: '$license',
        );
      }
    });

    blocTest<SaleBloc, SaleState>(
      'one that arrives before the catalog is kept until it does',
      build: build,
      setUp: () {
        when(repository.watchSellablePackagings).thenAnswer(
          (_) => Stream.fromFuture(
            Future.delayed(const Duration(milliseconds: 20), () => catalog),
          ),
        );
        when(repository.watchSellingStatus)
            .thenAnswer((_) => const Stream.empty());
      },
      act: (bloc) => bloc.add(const SaleEvent.started()),
      wait: const Duration(milliseconds: 60),
      expect: () => [ready.copyWith(sellingStatus: null)],
    );

    blocTest<SaleBloc, SaleState>(
      'one loaded meanwhile turns checkout on, and the cart stays',
      build: build,
      setUp: () {
        licensing.status = const LicenseStatus.none();
        when(repository.watchSellablePackagings)
            .thenAnswer((_) => Stream.value(catalog));
        when(repository.watchSellingStatus)
            .thenAnswer((_) => Stream.value(const SellingStatus.open()));
      },
      act: (bloc) async {
        bloc.add(const SaleEvent.started());
        await pumpEventQueue();
        bloc.add(
          const SaleEvent.barcodeEntered(barcode: '7751234000011', quantity: 1),
        );
        await pumpEventQueue();
        expect((bloc.state as SaleReady).canCheckout, isFalse);
        licensing.status = LicenseStatus.active(until: DateTime(2030));
      },
      verify: (bloc) {
        final state = bloc.state as SaleReady;
        expect(state.canCheckout, isTrue);
        expect(state.cart.lines, hasLength(1));
      },
    );
  });

  group('barcodeEntered', () {
    blocTest<SaleBloc, SaleState>(
      'BR-05: a scan adds one of the scanned packaging and selects its line',
      build: build,
      seed: () => ready,
      act: (bloc) => bloc.add(
        const SaleEvent.barcodeEntered(barcode: '7751234000011', quantity: 1),
      ),
      expect: () => [
        ready.copyWith(cart: cartOf([(rum(), 1)]), selectedLine: 0),
      ],
    );

    blocTest<SaleBloc, SaleState>(
      'F1 steps 4 and 5: the same code again adds the typed quantity to its '
      'line',
      build: build,
      seed: () => ready.copyWith(cart: cartOf([(rum(), 1)])),
      act: (bloc) => bloc.add(
        const SaleEvent.barcodeEntered(barcode: '7751234000011', quantity: 6),
      ),
      expect: () => [
        ready.copyWith(cart: cartOf([(rum(), 7)]), selectedLine: 0),
      ],
    );

    blocTest<SaleBloc, SaleState>(
      'BR-93: an unknown code is noticed first, and the field cleared',
      build: build,
      seed: () => ready.copyWith(query: '7750000000099'),
      act: (bloc) => bloc.add(
        const SaleEvent.barcodeEntered(barcode: '7750000000099', quantity: 3),
      ),
      expect: () => [
        ready.copyWith(unknownBarcode: '7750000000099', unknownQuantity: 3),
      ],
    );

    blocTest<SaleBloc, SaleState>(
      'BR-93: the same code again asks for quick add with its quantity',
      build: build,
      seed: () =>
          ready.copyWith(unknownBarcode: '7750000000099', unknownQuantity: 3),
      act: (bloc) => bloc.add(
        const SaleEvent.barcodeEntered(barcode: '7750000000099', quantity: 3),
      ),
      expect: () => [
        ready.copyWith(
          quickAddBarcode: '7750000000099',
          quickAddQuantity: 3,
          quickAddToken: 1,
        ),
      ],
    );

    blocTest<SaleBloc, SaleState>(
      'BR-93: "Darlo de alta" asks for quick add with the noticed code',
      build: build,
      seed: () =>
          ready.copyWith(unknownBarcode: '7750000000099', unknownQuantity: 2),
      act: (bloc) => bloc.add(const SaleEvent.quickAddRequested()),
      expect: () => [
        ready.copyWith(
          quickAddBarcode: '7750000000099',
          quickAddQuantity: 2,
          quickAddToken: 1,
        ),
      ],
    );

    blocTest<SaleBloc, SaleState>(
      'BR-93: typing something else drops the notice',
      build: build,
      seed: () => ready.copyWith(unknownBarcode: '7750000000099'),
      act: (bloc) => bloc.add(const SaleEvent.queryChanged('ron')),
      verify: (bloc) =>
          expect((bloc.state as SaleReady).unknownBarcode, isNull),
    );

    blocTest<SaleBloc, SaleState>(
      'the next line added clears the last sale',
      build: build,
      seed: () => ready.copyWith(
        lastSale: const RecordedSale(
          id: 'sale-1',
          receiptNumber: 12,
          total: 3200,
          occurredAt: 1,
        ),
        lastChange: 1800,
      ),
      act: (bloc) => bloc.add(
        const SaleEvent.barcodeEntered(barcode: '7751234000011', quantity: 1),
      ),
      verify: (bloc) {
        final state = bloc.state as SaleReady;
        expect(state.lastSale, isNull);
        expect(state.lastChange, isNull);
      },
    );

    blocTest<SaleBloc, SaleState>(
      'BR-04: a code on two packagings is reported, not resolved',
      build: build,
      seed: () => ready.copyWith(
        catalog: [
          ...catalog,
          rum().copyWith(packagingId: 'pack-other'),
        ],
      ),
      act: (bloc) => bloc.add(
        const SaleEvent.barcodeEntered(barcode: '7751234000011', quantity: 1),
      ),
      verify: (bloc) {
        final state = bloc.state as SaleReady;
        expect(state.cart.isEmpty, isTrue);
        expect(state.errorMessage, contains('7751234000011'));
      },
    );
  });

  group('name search (BR-08)', () {
    blocTest<SaleBloc, SaleState>(
      'should list the matches and move the highlight within them',
      build: build,
      seed: () => ready,
      act: (bloc) => bloc
        ..add(const SaleEvent.queryChanged('pilsen'))
        ..add(const SaleEvent.resultHighlightMoved(1))
        ..add(const SaleEvent.resultHighlightMoved(5)),
      verify: (bloc) {
        final state = bloc.state as SaleReady;
        expect(state.results.map((p) => p.packagingId), [
          'pack-pilsen-unit',
          'pack-pilsen-crate',
        ]);
        expect(state.highlightedResult, 1);
      },
    );

    blocTest<SaleBloc, SaleState>(
      'should add the picked packaging and clear the search',
      build: build,
      seed: () => ready.copyWith(query: 'jaba', highlightedResult: 0),
      act: (bloc) => bloc.add(
        const SaleEvent.packagingPicked(
          packagingId: 'pack-pilsen-crate',
          quantity: 2,
        ),
      ),
      expect: () => [
        ready.copyWith(cart: cartOf([(pilsenCrate(), 2)]), selectedLine: 0),
      ],
    );
  });

  group('lines', () {
    final twoLines = ready.copyWith(
      cart: cartOf([(pilsenCrate(), 1), (rum(), 1)]),
    );

    blocTest<SaleBloc, SaleState>(
      'the arrows select from the first line down, and stop at the ends',
      build: build,
      seed: () => twoLines,
      act: (bloc) => bloc
        ..add(const SaleEvent.lineSelectionMoved(1))
        ..add(const SaleEvent.lineSelectionMoved(1))
        ..add(const SaleEvent.lineSelectionMoved(1)),
      expect: () => [
        twoLines.copyWith(selectedLine: 0),
        twoLines.copyWith(selectedLine: 1),
      ],
    );

    blocTest<SaleBloc, SaleState>(
      'a quantity below 1 is ignored; Supr removes the line instead',
      build: build,
      seed: () => twoLines,
      act: (bloc) => bloc
        ..add(const SaleEvent.lineQuantityChanged(index: 1, quantity: 0))
        ..add(const SaleEvent.lineQuantityChanged(index: 1, quantity: 3)),
      expect: () => [
        twoLines.copyWith(
          cart: cartOf([(pilsenCrate(), 1), (rum(), 3)]),
          selectedLine: 1,
        ),
      ],
    );

    blocTest<SaleBloc, SaleState>(
      'BR-16: the chilled toggle applies the surcharge to the line',
      build: build,
      seed: () => twoLines,
      act: (bloc) => bloc.add(const SaleEvent.lineChilledToggled(0)),
      verify: (bloc) {
        final state = bloc.state as SaleReady;
        expect(state.cart.lines.first.isChilled, isTrue);
        expect(state.cart.lines.first.subtotal, 4800);
      },
    );

    blocTest<SaleBloc, SaleState>(
      'BR-33: the empties handed over reduce the deposits',
      build: build,
      seed: () => twoLines,
      act: (bloc) => bloc.add(
        const SaleEvent.lineExchangeChanged(
          index: 0,
          exchanged: {'prod-bottle': 12, 'prod-crate': 1},
        ),
      ),
      verify: (bloc) {
        final state = bloc.state as SaleReady;
        expect(state.cart.depositTotal, 0);
        expect(state.cart.total, 4500 + 3200);
      },
    );

    blocTest<SaleBloc, SaleState>(
      'removing a line selects the one above it',
      build: build,
      seed: () => twoLines.copyWith(selectedLine: 1),
      act: (bloc) => bloc.add(const SaleEvent.lineRemoved(1)),
      expect: () => [
        twoLines.copyWith(cart: cartOf([(pilsenCrate(), 1)]), selectedLine: 0),
      ],
    );

    test('BR-23: warns when the cart takes more than the stock, counting '
        'every line of the product', () {
      final state = ready.copyWith(
        catalog: [
          pilsenBottle(currentStock: 15),
          pilsenCrate(currentStock: 15),
        ],
        cart: cartOf([(pilsenCrate(currentStock: 15), 1), (pilsenBottle(), 3)]),
      );
      expect(state.exceedsStock(0), isFalse);
      final over = state.copyWith(
        cart: cartOf([(pilsenCrate(), 1), (pilsenBottle(), 4)]),
      );
      expect(over.exceedsStock(0), isTrue);
      expect(over.exceedsStock(1), isTrue);
      expect(over.stockOf(1), 15);
    });
  });

  group('quickAddReturned', () {
    final asked = ready.copyWith(
      quickAddBarcode: '7750000000099',
      quickAddQuantity: 2,
      quickAddToken: 1,
    );
    final created = rum().copyWith(
      productId: 'prod-new',
      packagingId: 'pack-new',
      barcode: '7750000000099',
    );

    blocTest<SaleBloc, SaleState>(
      'F1 unknown product: a saved product already in the catalog goes '
      'into the cart',
      build: build,
      seed: () => asked.copyWith(catalog: [...catalog, created]),
      act: (bloc) => bloc.add(
        const SaleEvent.quickAddReturned(
          barcode: '7750000000099',
          quantity: 2,
          saved: true,
        ),
      ),
      verify: (bloc) {
        final state = bloc.state as SaleReady;
        expect(state.cart, cartOf([(created, 2)]));
        expect(state.awaitingBarcode, isNull);
        expect(state.quickAddBarcode, isNull);
      },
    );

    blocTest<SaleBloc, SaleState>(
      'a product the catalog has not brought yet goes in when it arrives',
      build: build,
      seed: () => asked,
      act: (bloc) => bloc
        ..add(
          const SaleEvent.quickAddReturned(
            barcode: '7750000000099',
            quantity: 2,
            saved: true,
          ),
        )
        ..add(SaleEvent.catalogUpdated([...catalog, created])),
      verify: (bloc) {
        final state = bloc.state as SaleReady;
        expect(state.cart, cartOf([(created, 2)]));
        expect(state.awaitingBarcode, isNull);
      },
    );

    blocTest<SaleBloc, SaleState>(
      'leaving quick add without saving adds nothing',
      build: build,
      seed: () => asked,
      act: (bloc) => bloc
        ..add(
          const SaleEvent.quickAddReturned(
            barcode: '7750000000099',
            quantity: 2,
            saved: false,
          ),
        )
        ..add(SaleEvent.catalogUpdated([...catalog, created])),
      verify: (bloc) {
        final state = bloc.state as SaleReady;
        expect(state.cart.isEmpty, isTrue);
        expect(state.awaitingBarcode, isNull);
      },
    );

    blocTest<SaleBloc, SaleState>(
      'PR #10 review, suggestion 8: a code the next catalog does not bring is '
      'dropped, so it cannot fall into a later cart',
      build: build,
      seed: () => asked,
      act: (bloc) => bloc
        ..add(
          const SaleEvent.quickAddReturned(
            barcode: '7750000000099',
            quantity: 2,
            saved: true,
          ),
        )
        ..add(SaleEvent.catalogUpdated(catalog))
        ..add(SaleEvent.catalogUpdated([...catalog, created])),
      verify: (bloc) {
        final state = bloc.state as SaleReady;
        expect(state.cart.isEmpty, isTrue);
        expect(state.awaitingBarcode, isNull);
      },
    );
  });

  group('the catalog changes under the cart — PR #10 review, B1', () {
    final withRum = ready.copyWith(cart: cartOf([(rum(), 2)]), selectedLine: 0);
    final raised = rum().copyWith(price: 3500);

    blocTest<SaleBloc, SaleState>(
      'a new price shows in the cart at once: it is the one charged',
      build: build,
      seed: () => withRum,
      act: (bloc) =>
          bloc.add(SaleEvent.catalogUpdated([pilsenBottle(), raised])),
      verify: (bloc) {
        final state = bloc.state as SaleReady;
        expect(state.cart.lines.single.packaging, raised);
        expect(state.cart.total, 7000);
        expect(state.canCheckout, isTrue);
      },
    );

    blocTest<SaleBloc, SaleState>(
      'a packaging no longer sold stays in the cart and blocks checkout until '
      'removed',
      build: build,
      seed: () => withRum,
      act: (bloc) => bloc
        ..add(SaleEvent.catalogUpdated([pilsenBottle()]))
        ..add(const SaleEvent.lineRemoved(0)),
      expect: () => [
        isA<SaleReady>()
            .having((s) => s.unavailableLines, 'unavailable', {0})
            .having((s) => s.canCheckout, 'canCheckout', isFalse),
        isA<SaleReady>()
            .having((s) => s.cart.isEmpty, 'empty', isTrue)
            .having((s) => s.unavailableLines, 'unavailable', isEmpty),
      ],
    );
  });

  group('PR #10 review, B2: quantities', () {
    blocTest<SaleBloc, SaleState>(
      'a quantity typed but not valid is said, never read as 1',
      build: build,
      seed: () => ready,
      act: (bloc) => bloc.add(const SaleEvent.typedQuantityRefused()),
      expect: () => [
        ready.copyWith(
          errorMessage:
              'La cantidad va de 1 a 999,999. Corrígela y vuelve a dar Enter.',
        ),
      ],
    );

    blocTest<SaleBloc, SaleState>(
      'a line is not set over 999,999',
      build: build,
      seed: () => ready.copyWith(cart: cartOf([(rum(), 1)]), selectedLine: 0),
      act: (bloc) => bloc.add(
        const SaleEvent.lineQuantityChanged(
          index: 0,
          quantity: CartLine.maxQuantity + 1,
        ),
      ),
      expect: () => <SaleState>[],
    );
  });

  group('checkoutConfirmed', () {
    final withRum = ready.copyWith(cart: cartOf([(rum(), 1)]), selectedLine: 0);

    blocTest<SaleBloc, SaleState>(
      'F1 step 10: a recorded sale empties the cart and shows its number and '
      'change',
      build: build,
      seed: () => withRum,
      setUp: () =>
          when(() => recordSale(any()))
              .thenAnswer((_) async => const Success(recorded)),
      act: (bloc) => bloc.add(
        const SaleEvent.checkoutConfirmed(payments: cashPayment, change: 1800),
      ),
      expect: () => [
        withRum.copyWith(isSaving: true),
        ready.copyWith(
          lastSale: recorded,
          lastChange: 1800,
          lastPayments: cashPayment,
        ),
      ],
      verify: (_) => verify(
        () => recordSale(
          RecordSaleParams(
            cart: withRum.cart,
            payments: cashPayment,
            change: 1800,
          ),
        ),
      ).called(1),
    );

    blocTest<SaleBloc, SaleState>(
      'PR #10 review, suggestion 1: a scan while the sale is saving stays in '
      'the cart',
      build: build,
      seed: () => withRum,
      setUp: () => when(() => recordSale(any())).thenAnswer((_) async {
        // The save takes a moment; the scan arrives within it.
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return const Success(recorded);
      }),
      act: (bloc) async {
        bloc.add(
          const SaleEvent.checkoutConfirmed(payments: cashPayment, change: 0),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const SaleEvent.barcodeEntered(barcode: '7750182000123', quantity: 1),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
      },
      verify: (bloc) {
        final state = bloc.state as SaleReady;
        expect(state.cart, cartOf([(pilsenBottle(), 1)]));
        expect(state.selectedLine, 0);
        expect(state.lastSale, recorded);
      },
    );

    blocTest<SaleBloc, SaleState>(
      'a read that fails while it saves does not make the recorded sale look '
      'refused',
      build: build,
      seed: () => withRum,
      setUp: () => when(() => recordSale(any())).thenAnswer((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return const Success(recorded);
      }),
      act: (bloc) async {
        bloc.add(
          const SaleEvent.checkoutConfirmed(payments: cashPayment, change: 0),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(const SaleEvent.loadFailed());
        await Future<void>.delayed(const Duration(milliseconds: 20));
      },
      verify: (bloc) {
        final state = bloc.state as SaleReady;
        expect(state.lastSale, recorded);
        expect(state.errorMessage, isNull);
      },
    );

    blocTest<SaleBloc, SaleState>(
      'BR-21: a refused sale keeps the cart and shows why; a session refusal '
      'reads the session again (PR #10 review, suggestion 6)',
      build: build,
      seed: () => withRum,
      setUp: () {
        when(() => recordSale(any())).thenAnswer(
          (_) async => const Error(
            AppError.business(
              message: SalesStrings.noOpenSession,
              code: 'BR-20',
              context: 'recordSale',
            ),
          ),
        );
        when(
          repository.watchSellingStatus,
        ).thenAnswer((_) => Stream.value(const SellingStatus.noOpenSession()));
      },
      act: (bloc) => bloc.add(
        const SaleEvent.checkoutConfirmed(payments: cashPayment, change: 0),
      ),
      expect: () => [
        withRum.copyWith(isSaving: true),
        withRum.copyWith(errorMessage: SalesStrings.noOpenSession),
        withRum.copyWith(
          errorMessage: SalesStrings.noOpenSession,
          sellingStatus: const SellingStatus.noOpenSession(),
        ),
      ],
      verify: (_) => verify(repository.watchSellingStatus).called(1),
    );

    blocTest<SaleBloc, SaleState>(
      'a refusal that is not about the session does not read it again',
      build: build,
      seed: () => withRum,
      setUp: () => when(() => recordSale(any())).thenAnswer(
        (_) async => const Error(
          AppError.validation(
            message: SalesStrings.paymentInvalid,
            code: 'amount',
            context: 'recordSale',
          ),
        ),
      ),
      act: (bloc) => bloc.add(
        const SaleEvent.checkoutConfirmed(payments: cashPayment, change: 0),
      ),
      expect: () => [
        withRum.copyWith(isSaving: true),
        withRum.copyWith(errorMessage: SalesStrings.paymentInvalid),
      ],
      verify: (_) => verifyNever(repository.watchSellingStatus),
    );

    blocTest<SaleBloc, SaleState>(
      'a second confirm while saving is ignored',
      build: build,
      seed: () => withRum.copyWith(isSaving: true),
      act: (bloc) => bloc.add(
        const SaleEvent.checkoutConfirmed(payments: cashPayment, change: 0),
      ),
      expect: () => <SaleState>[],
      verify: (_) => verifyNever(() => recordSale(any())),
    );
  });

  test('BR-20, BR-76: checkout needs an open session of today and a cart', () {
    final withRum = ready.copyWith(cart: cartOf([(rum(), 1)]));
    expect(withRum.canCheckout, isTrue);
    expect(ready.canCheckout, isFalse);
    expect(
      withRum
          .copyWith(sellingStatus: const SellingStatus.noOpenSession())
          .canCheckout,
      isFalse,
    );
    expect(
      withRum
          .copyWith(
            sellingStatus: SellingStatus.earlierDaySession(
              businessDay: DateTime(2026, 12, 9),
              daysBehind: 1,
            ),
          )
          .canCheckout,
      isFalse,
    );
  });

  blocTest<SaleBloc, SaleState>(
    'should dismiss the message',
    build: build,
    seed: () => ready.copyWith(errorMessage: 'x'),
    act: (bloc) => bloc.add(const SaleEvent.messageDismissed()),
    expect: () => [ready],
  );

  blocTest<SaleBloc, SaleState>(
    'BR-80: should keep who may buy on the tab, read before the catalog or '
    'after',
    build: build,
    setUp: () {
      when(repository.watchTabCustomers)
          .thenAnswer((_) => Stream.value(const [_tabCustomer]));
      when(repository.watchSellablePackagings)
          .thenAnswer((_) => Stream.value(catalog));
      when(repository.watchSellingStatus)
          .thenAnswer((_) => Stream.value(const SellingStatus.open()));
    },
    act: (bloc) => bloc.add(const SaleEvent.started()),
    verify: (bloc) =>
        expect((bloc.state as SaleReady).tabCustomers, const [_tabCustomer]),
  );

  blocTest<SaleBloc, SaleState>(
    'BR-80: should record the sale on the tab of the customer picked',
    build: build,
    setUp: () =>
        when(() => recordSale(any()))
            .thenAnswer((_) async => const Success(recorded)),
    seed: () => ready.copyWith(cart: cartOf([(rum(), 1)])),
    act: (bloc) => bloc.add(
      const SaleEvent.checkoutConfirmed(
        payments: [SalePayment(method: PaymentMethod.tab, amount: 3200)],
        change: 0,
        customerId: 'customer-1',
      ),
    ),
    verify: (_) {
      final params =
          verify(() => recordSale(captureAny())).captured.single
              as RecordSaleParams;
      expect(params.customerId, 'customer-1');
    },
  );
}

const _tabCustomer = TabCustomer(
  id: 'customer-1',
  name: 'Cliente Uno',
  phone: null,
  balance: 0,
  creditLimit: 0,
);
