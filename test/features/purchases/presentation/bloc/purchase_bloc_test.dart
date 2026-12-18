import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/administrator_pin.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/entities/handed_returnable.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_product.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_document_type.dart';
import 'package:licoreria_system/features/purchases/domain/entities/recorded_purchase.dart';
import 'package:licoreria_system/features/purchases/domain/entities/supplier.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/record_purchase_usecase.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/save_supplier_usecase.dart';
import 'package:licoreria_system/features/purchases/presentation/bloc/purchase_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/purchases_fixtures.dart';
import '../../../../support/purchases_mocks.dart';
import '../../../../support/user_fixtures.dart';

void main() {
  late MockPurchasesRepository repository;
  late MockAdministratorPin administratorPin;
  late MockRecordPurchaseUseCase recordPurchase;
  late MockSuppliersRepository suppliersRepository;
  late MockSaveSupplierUseCase saveSupplier;

  // 14 bottles on hand at S/ 2.50.
  final pilsen = buildPurchasableProduct(
    id: 'pilsen',
    name: 'Cerveza Pilsen 650ml',
    currentStock: 14,
    averageCost: 250,
    packagings: [
      buildPurchasablePackaging(
        id: 'pilsen-unit',
        barcode: '111111',
        price: 300,
      ),
      buildPurchasablePackaging(
        id: 'pilsen-crate',
        name: 'Jaba x12',
        factor: 12,
        barcode: null,
        price: 4500,
      ),
      buildPurchasablePackaging(
        id: 'pilsen-six',
        name: 'Six-pack',
        factor: 6,
        barcode: '333333',
        isPurchaseType: false,
        price: 1900,
      ),
    ],
  );
  final rum = buildPurchasableProduct(
    id: 'rum',
    name: 'Ron Cartavio 750ml',
    packagings: [buildPurchasablePackaging(id: 'rum-unit', barcode: '222222')],
  );
  final catalog = [pilsen, rum];
  final suppliers = [
    buildSupplier(ruc: '20000000001'),
    buildSupplier(id: 'supplier-2', name: 'Proveedor Sin RUC'),
  ];
  final authorization = AdministratorAuthorization.forTesting();
  const recorded = RecordedPurchase(
    purchaseId: 'purchase-1',
    total: 14400,
    products: [],
    supplierName: null,
    handedReturnables: [],
  );
  const panel = PurchaseState.authorizing(
    administratorId: 'user-admin',
    administratorName: 'Rosa',
    pin: '',
    checking: false,
    errorMessage: null,
  );

  setUpAll(() {
    registerFallbackValue(
      const RecordPurchaseParams(
        lines: [],
        documentType: PurchaseDocumentType.none,
        documentNumber: '',
        authorization: null,
        supplierId: null,
        handedReturnables: [],
      ),
    );
    registerFallbackValue(
      const SaveSupplierParams(
        id: null,
        name: '',
        ruc: '',
        phone: '',
        notes: '',
      ),
    );
  });

  setUp(() {
    repository = MockPurchasesRepository();
    administratorPin = MockAdministratorPin();
    recordPurchase = MockRecordPurchaseUseCase();
    suppliersRepository = MockSuppliersRepository();
    saveSupplier = MockSaveSupplierUseCase();
    when(suppliersRepository.watchSuppliers)
        .thenAnswer((_) => Stream.value(suppliers));
    when(repository.watchPurchasableProducts)
        .thenAnswer((_) => Stream.value(catalog));
    when(administratorPin.activeAdministrator)
        .thenAnswer((_) async => Success(buildUser()));
    when(
      () => administratorPin.authorize(
        administratorId: 'user-admin',
        pin: '1234',
      ),
    ).thenAnswer((_) async => Success(authorization));
    when(() => recordPurchase(any()))
        .thenAnswer((_) async => const Success(recorded));
  });

  PurchaseBloc build(CurrentUser user) => PurchaseBloc(
    repository,
    user,
    administratorPin,
    recordPurchase,
    suppliersRepository,
    saveSupplier,
  );

  PurchaseBloc admin() => build(signedInAdmin());
  PurchaseBloc assistant() => build(signedInAssistant());

  PurchaseWriting writing(PurchaseBloc bloc) => bloc.state as PurchaseWriting;

  /// Lets the streams, the PIN check and the use case answer.
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  /// The tab opens, and the catalog and the administrator are read.
  Future<void> open(PurchaseBloc bloc) async {
    bloc.add(const PurchaseEvent.started());
    await settle();
  }

  /// The tab opens for the assistant, and the administrator types [pin].
  Future<void> authorize(PurchaseBloc bloc, {String pin = '1234'}) async {
    await open(bloc);
    bloc
      ..add(PurchaseEvent.pinChanged(pin))
      ..add(const PurchaseEvent.authorizationRequested());
    await settle();
  }

  /// Adds what [barcode] finds, as a scan and Enter do.
  void scan(PurchaseBloc bloc, String barcode) => bloc
    ..add(PurchaseEvent.queryChanged(barcode))
    ..add(const PurchaseEvent.querySubmitted());

  /// A line of 6 bottles of rum at S/ 24.00 each.
  void addRum(PurchaseBloc bloc, {required int key}) {
    scan(bloc, '222222');
    bloc
      ..add(PurchaseEvent.linePacksChanged(key: key, text: '6'))
      ..add(PurchaseEvent.lineCostChanged(key: key, text: '24'));
  }

  group('BR-115: who writes the purchase', () {
    blocTest<PurchaseBloc, PurchaseState>(
      'the administrator starts writing, with no authorization',
      build: admin,
      act: open,
      verify: (bloc) {
        final state = writing(bloc);
        expect(state.catalog, catalog);
        expect(state.lines, isEmpty);
        expect(state.authorization, isNull);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'the assistant starts on the authorization panel, with the '
      "administrator's name",
      build: assistant,
      act: open,
      expect: () => [panel],
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'BR-117: a PIN shorter than 4 digits is never checked',
      build: assistant,
      act: (bloc) => authorize(bloc, pin: '123'),
      verify: (bloc) {
        verifyNever(
          () => administratorPin.authorize(
            administratorId: any(named: 'administratorId'),
            pin: any(named: 'pin'),
          ),
        );
        expect((bloc.state as PurchaseAuthorizing).pin, '123');
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'BR-111: a wrong PIN says so, and the panel stays, empty',
      build: assistant,
      setUp: () =>
          when(
            () => administratorPin.authorize(
              administratorId: 'user-admin',
              pin: '9999',
            ),
          ).thenAnswer(
            (_) async => const Error(
              AppError.business(
                message: AppStrings.wrongPin,
                code: 'BR-111',
                context: 'checkPin',
              ),
            ),
          ),
      act: (bloc) => authorize(bloc, pin: '9999'),
      verify: (bloc) => expect(
        bloc.state,
        (panel as PurchaseAuthorizing).copyWith(
          errorMessage: AppStrings.wrongPin,
        ),
      ),
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'BR-117: a waiting administrator is told how long',
      build: assistant,
      setUp: () =>
          when(
            () => administratorPin.authorize(
              administratorId: 'user-admin',
              pin: '1234',
            ),
          ).thenAnswer(
            (_) async => Error(
              AppError.business(
                message: AppStrings.replace(AppStrings.pinLocked, {
                  'wait': '30 s',
                }),
                code: 'BR-117',
                context: 'checkPin',
              ),
            ),
          ),
      act: authorize,
      verify: (bloc) => expect(
        (bloc.state as PurchaseAuthorizing).errorMessage,
        AppStrings.replace(AppStrings.pinLocked, {'wait': '30 s'}),
      ),
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'BR-115: a right PIN opens the purchase, authorized by her',
      build: assistant,
      act: authorize,
      verify: (bloc) {
        final state = writing(bloc);
        expect(state.authorization, authorization);
        expect(state.authorization?.administratorName, 'Rosa');
        expect(state.catalog, catalog);
      },
    );
  });

  group('lines — BR-03', () {
    blocTest<PurchaseBloc, PurchaseState>(
      'a scanned packaging bought in is chosen, and the focus goes to its '
      'packs',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        scan(bloc, '111111');
      },
      verify: (bloc) {
        final state = writing(bloc);
        expect(state.lines, hasLength(1));
        expect(state.lines.single.packaging?.id, 'pilsen-unit');
        expect(state.query, isEmpty);
        expect(state.focus?.field, LineField.packs);
        expect(state.focus?.key, state.lines.single.key);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'an unknown code adds nothing, and the field keeps it',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        scan(bloc, '999999');
      },
      verify: (bloc) {
        final state = writing(bloc);
        expect(state.lines, isEmpty);
        expect(state.query, '999999');
        expect(
          state.message,
          AppStrings.replace(PurchasesStrings.barcodeUnknown, {
            'barcode': '999999',
          }),
        );
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'the same product and packaging again adds no line: it takes her to '
      "that line's packs",
      build: admin,
      act: (bloc) async {
        await open(bloc);
        scan(bloc, '111111');
        bloc.add(const PurchaseEvent.linePacksChanged(key: 0, text: '3'));
        scan(bloc, '111111');
      },
      verify: (bloc) {
        final state = writing(bloc);
        expect(state.lines, hasLength(1));
        expect(state.lines.single.packsText, '3');
        expect(state.focus?.field, LineField.packs);
        expect(state.focus?.key, 0);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      "the same product with no packaging again takes her to that line's "
      'packaging',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        // A sale-only packaging scanned: none is chosen.
        scan(bloc, '333333');
        scan(bloc, '333333');
      },
      verify: (bloc) {
        final state = writing(bloc);
        expect(state.lines, hasLength(1));
        expect(state.lines.single.packaging, isNull);
        expect(state.focus?.field, LineField.packaging);
        expect(state.focus?.key, 0);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'the same product in another packaging is a line of its own',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        scan(bloc, '111111');
        scan(bloc, '333333');
        bloc.add(
          const PurchaseEvent.linePackagingChosen(
            key: 1,
            packagingId: 'pilsen-crate',
          ),
        );
      },
      verify: (bloc) => expect(
        writing(bloc).lines.map((l) => l.packaging?.id),
        ['pilsen-unit', 'pilsen-crate'],
      ),
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'choosing on the picker a packaging another line has keeps both lines',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        scan(bloc, '111111');
        scan(bloc, '333333');
        bloc.add(
          const PurchaseEvent.linePackagingChosen(
            key: 1,
            packagingId: 'pilsen-unit',
          ),
        );
      },
      verify: (bloc) => expect(
        writing(bloc).lines.map((l) => l.packaging?.id),
        ['pilsen-unit', 'pilsen-unit'],
      ),
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'a name Entered adds the highlighted product, its only packaging '
      'chosen on its own',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        bloc
          ..add(const PurchaseEvent.queryChanged('cartavio'))
          ..add(const PurchaseEvent.querySubmitted());
      },
      verify: (bloc) {
        final state = writing(bloc);
        expect(state.lines.single.product.id, 'rum');
        expect(state.lines.single.packaging?.id, 'rum-unit');
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'a line can be removed',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        scan(bloc, '111111');
        scan(bloc, '222222');
        bloc.add(const PurchaseEvent.lineRemoved(0));
      },
      verify: (bloc) =>
          expect(writing(bloc).lines.map((l) => l.product.id), ['rum']),
    );
  });

  group('BR-61: the cost after, as she types', () {
    blocTest<PurchaseBloc, PurchaseState>(
      'counts only the valid lines of the product',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        scan(bloc, '111111');
        bloc
          ..add(const PurchaseEvent.linePacksChanged(key: 0, text: '24'))
          ..add(const PurchaseEvent.lineCostChanged(key: 0, text: '3.10'));
        // A second line with no packs nor cost yet: left out.
        scan(bloc, '333333');
        bloc.add(
          const PurchaseEvent.linePackagingChosen(
            key: 1,
            packagingId: 'pilsen-crate',
          ),
        );
      },
      // (14 × 250 + 24 × 310) / 38 = 287.9
      verify: (bloc) => expect(writing(bloc).costAfter('pilsen'), 288),
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'with no valid line, there is no cost after and no warning',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        scan(bloc, '111111');
        bloc.add(const PurchaseEvent.linePacksChanged(key: 0, text: '24'));
      },
      verify: (bloc) {
        final state = writing(bloc);
        expect(state.costAfter('pilsen'), isNull);
        expect(state.warningsOf('pilsen'), isEmpty);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'BR-66: warns of each price under the cost after',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        scan(bloc, '111111');
        bloc
          ..add(const PurchaseEvent.linePacksChanged(key: 0, text: '24'))
          ..add(const PurchaseEvent.lineCostChanged(key: 0, text: '4.00'));
      },
      // (14 × 250 + 24 × 400) / 38 = 344.7: the bottle at 3.00 and the
      // six-pack at 19.00 sell under 3.45 and 20.70; the crate at 45.00
      // does not, under 41.40.
      verify: (bloc) => expect(
        writing(bloc).warningsOf('pilsen').map((w) => w.packagingName),
        ['Unidad', 'Six-pack'],
      ),
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'the total is the sum of the subtotals',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        scan(bloc, '111111');
        scan(bloc, '222222');
        bloc
          ..add(const PurchaseEvent.linePacksChanged(key: 0, text: '2'))
          ..add(const PurchaseEvent.lineCostChanged(key: 0, text: '3.10'))
          ..add(const PurchaseEvent.linePacksChanged(key: 1, text: '3'))
          ..add(const PurchaseEvent.lineCostChanged(key: 1, text: '1,000.50'));
      },
      verify: (bloc) => expect(writing(bloc).total, 620 + 300150),
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'BR-06: a line follows the catalog, and keeps the packaging she chose',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        scan(bloc, '111111');
        bloc.add(
          PurchaseEvent.catalogUpdated([
            pilsen.copyWith(
              currentStock: 0,
              packagings: [
                pilsen.packagings.first.copyWith(factor: 2),
                ...pilsen.packagings.skip(1),
              ],
            ),
            rum,
          ]),
        );
      },
      verify: (bloc) {
        final line = writing(bloc).lines.single;
        expect(line.product.currentStock, 0);
        expect(line.packaging?.factor, 1);
      },
    );
  });

  group('saving — ADR-0039', () {
    blocTest<PurchaseBloc, PurchaseState>(
      'with a line wrong, records nothing and shows the errors under its '
      'fields; then they follow what she types',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        scan(bloc, '333333');
        await settle();
        // Before saving, nothing is shown.
        expect(writing(bloc).errorsOf(writing(bloc).lines.single), (
          packaging: null,
          packs: null,
          cost: null,
          subtotal: null,
        ));
        bloc.add(const PurchaseEvent.recordRequested());
        await settle();
        expect(writing(bloc).errorsOf(writing(bloc).lines.single), (
          packaging: PurchasesStrings.packagingRequired,
          packs: PurchasesStrings.packsRequired,
          cost: PurchasesStrings.costRequired,
          subtotal: null,
        ));
        bloc
          ..add(
            const PurchaseEvent.linePackagingChosen(
              key: 0,
              packagingId: 'pilsen-crate',
            ),
          )
          ..add(const PurchaseEvent.linePacksChanged(key: 0, text: '2'))
          ..add(const PurchaseEvent.lineCostChanged(key: 0, text: '12.5.0'));
      },
      verify: (bloc) {
        verifyNever(() => recordPurchase(any()));
        final state = writing(bloc);
        expect(state.errorsOf(state.lines.single), (
          packaging: null,
          packs: null,
          cost: PurchasesStrings.amountInvalid,
          subtotal: null,
        ));
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'a subtotal over the cap is refused under its line',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        scan(bloc, '222222');
        bloc
          ..add(const PurchaseEvent.linePacksChanged(key: 0, text: '2'))
          ..add(const PurchaseEvent.lineCostChanged(key: 0, text: '999,999.99'))
          ..add(const PurchaseEvent.recordRequested());
      },
      verify: (bloc) {
        verifyNever(() => recordPurchase(any()));
        final state = writing(bloc);
        expect(
          state.errorsOf(state.lines.single).subtotal,
          PurchasesStrings.subtotalTooLarge,
        );
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'a total over the cap is refused under the total',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        scan(bloc, '222222');
        scan(bloc, '111111');
        bloc
          ..add(const PurchaseEvent.linePacksChanged(key: 0, text: '1'))
          ..add(const PurchaseEvent.lineCostChanged(key: 0, text: '999,999.99'))
          ..add(const PurchaseEvent.linePacksChanged(key: 1, text: '1'))
          ..add(const PurchaseEvent.lineCostChanged(key: 1, text: '1'))
          ..add(const PurchaseEvent.recordRequested());
      },
      verify: (bloc) {
        verifyNever(() => recordPurchase(any()));
        expect(writing(bloc).totalError, PurchasesStrings.totalTooLarge);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'records what is on screen, with the authorization, and shows the '
      'summary',
      build: assistant,
      act: (bloc) async {
        await authorize(bloc);
        addRum(bloc, key: 0);
        bloc
          ..add(
            const PurchaseEvent.documentTypeChanged(
              PurchaseDocumentType.invoice,
            ),
          )
          ..add(const PurchaseEvent.documentNumberChanged('F001-9'))
          ..add(const PurchaseEvent.recordRequested());
        await settle();
      },
      verify: (bloc) {
        final params =
            verify(() => recordPurchase(captureAny())).captured.single
                as RecordPurchaseParams;
        expect(params.authorization, authorization);
        expect(params.documentType, PurchaseDocumentType.invoice);
        expect(params.documentNumber, 'F001-9');
        expect(params.lines.single.product.id, 'rum');
        expect(params.lines.single.packaging?.id, 'rum-unit');
        expect(params.lines.single.packs, 6);
        expect(params.lines.single.costPerPack, 2400);
        expect(bloc.state, const PurchaseState.recorded(recorded));
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'BR-06: a refused purchase keeps its lines as they were, with the '
      'reason',
      build: admin,
      setUp: () => when(() => recordPurchase(any())).thenAnswer(
        (_) async => const Error(
          AppError.business(
            message: 'cambió',
            code: 'BR-06',
            context: 'recordPurchase',
          ),
        ),
      ),
      act: (bloc) async {
        await open(bloc);
        addRum(bloc, key: 0);
        bloc.add(const PurchaseEvent.recordRequested());
        await settle();
      },
      verify: (bloc) {
        final state = writing(bloc);
        expect(state.message, 'cambió');
        expect(state.recording, isFalse);
        expect(state.lines.single.packsText, '6');
        expect(state.lines.single.costText, '24');
      },
    );
  });

  group('BR-115: discarding and starting again end the authorization', () {
    blocTest<PurchaseBloc, PurchaseState>(
      'discarding clears the lines, and the administrator writes a new one',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        addRum(bloc, key: 0);
        bloc.add(const PurchaseEvent.discarded());
      },
      verify: (bloc) {
        final state = writing(bloc);
        expect(state.lines, isEmpty);
        expect(state.authorization, isNull);
        expect(state.catalog, catalog);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'discarding puts the assistant back on the panel',
      build: assistant,
      act: (bloc) async {
        await authorize(bloc);
        addRum(bloc, key: 0);
        bloc.add(const PurchaseEvent.discarded());
      },
      verify: (bloc) => expect(bloc.state, panel),
    );

    blocTest<PurchaseBloc, PurchaseState>(
      '"Nueva compra" after recording gives the administrator an empty '
      'purchase',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        addRum(bloc, key: 0);
        bloc
          ..add(
            const PurchaseEvent.documentTypeChanged(
              PurchaseDocumentType.invoice,
            ),
          )
          ..add(const PurchaseEvent.recordRequested());
        await settle();
        bloc.add(const PurchaseEvent.newPurchaseStarted());
      },
      verify: (bloc) {
        final state = writing(bloc);
        expect(state.lines, isEmpty);
        expect(state.documentType, PurchaseDocumentType.none);
        expect(state.showErrors, isFalse);
        expect(state.catalog, catalog);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      '"Nueva compra" after recording returns the assistant to the panel',
      build: assistant,
      act: (bloc) async {
        await authorize(bloc);
        addRum(bloc, key: 0);
        bloc.add(const PurchaseEvent.recordRequested());
        await settle();
        bloc.add(const PurchaseEvent.newPurchaseStarted());
      },
      verify: (bloc) => expect(bloc.state, panel),
    );
  });

  group('a catalog or an administrator that cannot be read', () {
    const failed = PurchaseState.failed(PurchasesStrings.loadFailed);
    const readError = AppError.persistence(
      message: 'disk I/O error',
      code: null,
      context: 'watchPurchasableProducts',
    );
    late StreamController<List<PurchasableProduct>> products;

    /// The catalog as a stream the test feeds, or fails.
    void controlled() {
      products = StreamController<List<PurchasableProduct>>();
      when(repository.watchPurchasableProducts)
          .thenAnswer((_) => products.stream);
    }

    blocTest<PurchaseBloc, PurchaseState>(
      'the administrator is told the catalog could not be read, in place of '
      'the purchase',
      build: admin,
      setUp: () =>
          when(repository.watchPurchasableProducts)
              .thenAnswer((_) => Stream.error(Exception('disk'))),
      act: open,
      expect: () => [failed],
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'the assistant is told the catalog could not be read when the active '
      'administrator cannot be read, and never sees the panel',
      build: assistant,
      setUp: () => when(administratorPin.activeAdministrator).thenAnswer(
        (_) async => const Error(
          AppError.persistence(
            message: 'disk I/O error',
            code: null,
            context: 'activeAdministrator',
          ),
        ),
      ),
      act: open,
      expect: () => [failed],
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'a catalog that fails to read replaces the authorization panel',
      build: assistant,
      setUp: controlled,
      act: (bloc) async {
        await open(bloc);
        products.addError(readError);
        await settle();
      },
      tearDown: () => products.close(),
      expect: () => [panel, failed],
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'a catalog that fails while the administrator is still being read is '
      'not covered by the panel',
      build: assistant,
      setUp: controlled,
      act: (bloc) async {
        final administrator = Completer<Result<User, AppError>>();
        when(administratorPin.activeAdministrator)
            .thenAnswer((_) => administrator.future);
        bloc.add(const PurchaseEvent.started());
        await settle();
        products.addError(readError);
        await settle();
        administrator.complete(Success(buildUser()));
        await settle();
      },
      tearDown: () => products.close(),
      expect: () => [failed],
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'a purchase being written is replaced, and "Registrar compra" then '
      'records nothing',
      build: admin,
      setUp: controlled,
      act: (bloc) async {
        bloc.add(const PurchaseEvent.started());
        await settle();
        products.add(catalog);
        await settle();
        addRum(bloc, key: 0);
        await settle();
        expect(writing(bloc).lines, hasLength(1));
        products.addError(readError);
        await settle();
        bloc.add(const PurchaseEvent.recordRequested());
        await settle();
      },
      tearDown: () => products.close(),
      verify: (bloc) {
        expect(bloc.state, failed);
        verifyNever(() => recordPurchase(any()));
      },
    );
  });

  group('BR-127: the supplier', () {
    final demo = buildSupplier(ruc: '20000000001');
    final noRuc = buildSupplier(id: 'supplier-2', name: 'Proveedor Sin RUC');
    final saved = buildSupplier(id: 'supplier-3', name: 'Bebidas Andinas');
    late StreamController<List<Supplier>> listed;

    /// The suppliers as a stream the test feeds, or fails.
    void controlledSuppliers() {
      listed = StreamController<List<Supplier>>();
      when(suppliersRepository.watchSuppliers).thenAnswer((_) => listed.stream);
    }

    void choose(PurchaseBloc bloc, String? id) =>
        bloc.add(PurchaseEvent.supplierChosen(id));

    void submit(PurchaseBloc bloc) => bloc.add(
      const PurchaseEvent.supplierSubmitted(
        name: 'Bebidas Andinas',
        ruc: '',
        phone: '',
        notes: '',
      ),
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'a new purchase starts with "Sin proveedor", and lists the suppliers '
      'there are',
      build: admin,
      act: open,
      verify: (bloc) {
        final state = writing(bloc);
        expect(state.supplier, isNull);
        expect(state.suppliers, suppliers);
        expect(state.suppliersFailed, isFalse);
        expect(state.mayManageSuppliers, isTrue);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'BR-113: the authorized assistant chooses among the suppliers, and may '
      'not register one',
      build: assistant,
      act: authorize,
      verify: (bloc) {
        final state = writing(bloc);
        expect(state.supplier, isNull);
        expect(state.suppliers, suppliers);
        expect(state.mayManageSuppliers, isFalse);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'a supplier chosen is not carried past a discard',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        addRum(bloc, key: 0);
        choose(bloc, 'supplier-1');
        await settle();
        expect(writing(bloc).supplier, demo);
        bloc.add(const PurchaseEvent.discarded());
      },
      verify: (bloc) => expect(writing(bloc).supplier, isNull),
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'a supplier chosen is not carried to the purchase after "Nueva '
      'compra"',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        addRum(bloc, key: 0);
        choose(bloc, 'supplier-1');
        bloc.add(const PurchaseEvent.recordRequested());
        await settle();
        bloc.add(const PurchaseEvent.newPurchaseStarted());
      },
      verify: (bloc) {
        final state = writing(bloc);
        expect(state.supplier, isNull);
        expect(state.suppliers, suppliers);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'the authorized assistant\'s next purchase starts with "Sin '
      'proveedor" too',
      build: assistant,
      act: (bloc) async {
        await authorize(bloc);
        addRum(bloc, key: 0);
        choose(bloc, 'supplier-1');
        bloc.add(const PurchaseEvent.recordRequested());
        await settle();
        bloc.add(const PurchaseEvent.newPurchaseStarted());
        await settle();
        bloc
          ..add(const PurchaseEvent.pinChanged('1234'))
          ..add(const PurchaseEvent.authorizationRequested());
        await settle();
      },
      verify: (bloc) => expect(writing(bloc).supplier, isNull),
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'choosing a supplier, then "Sin proveedor", changes nothing else on '
      'the purchase',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        addRum(bloc, key: 0);
        bloc
          ..add(
            const PurchaseEvent.documentTypeChanged(
              PurchaseDocumentType.invoice,
            ),
          )
          ..add(const PurchaseEvent.documentNumberChanged('F001-9'));
        await settle();
        final before = writing(bloc);
        choose(bloc, 'supplier-1');
        await settle();
        final chosen = writing(bloc);
        choose(bloc, null);
        await settle();
        final none = writing(bloc);
        for (final state in [chosen, none]) {
          expect(state.lines, before.lines);
          expect(state.documentType, before.documentType);
          expect(state.documentNumber, before.documentNumber);
          expect(state.total, before.total);
        }
        expect(before.total, 14400);
        expect(chosen.supplier, demo);
        expect(none.supplier, isNull);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'the supplier cannot be changed while the purchase is being recorded',
      build: admin,
      setUp: () {
        final pending = Completer<Result<RecordedPurchase, AppError>>();
        when(() => recordPurchase(any())).thenAnswer((_) => pending.future);
      },
      act: (bloc) async {
        await open(bloc);
        addRum(bloc, key: 0);
        choose(bloc, 'supplier-1');
        bloc.add(const PurchaseEvent.recordRequested());
        await settle();
        choose(bloc, 'supplier-2');
        choose(bloc, null);
        await settle();
      },
      verify: (bloc) {
        expect(writing(bloc).recording, isTrue);
        expect(writing(bloc).supplier, demo);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'recording sends the supplier chosen',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        addRum(bloc, key: 0);
        choose(bloc, 'supplier-2');
        bloc.add(const PurchaseEvent.recordRequested());
        await settle();
      },
      verify: (bloc) {
        final params =
            verify(() => recordPurchase(captureAny())).captured.single
                as RecordPurchaseParams;
        expect(params.supplierId, 'supplier-2');
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'recording with "Sin proveedor" sends none',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        addRum(bloc, key: 0);
        choose(bloc, 'supplier-2');
        choose(bloc, null);
        bloc.add(const PurchaseEvent.recordRequested());
        await settle();
      },
      verify: (bloc) {
        final params =
            verify(() => recordPurchase(captureAny())).captured.single
                as RecordPurchaseParams;
        expect(params.supplierId, isNull);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'ADR-0022: a supplier chosen and renamed stays chosen with its new '
      'name; one that leaves the list clears to "Sin proveedor"',
      build: admin,
      setUp: controlledSuppliers,
      act: (bloc) async {
        await open(bloc);
        listed.add([demo, noRuc]);
        await settle();
        choose(bloc, 'supplier-1');
        await settle();
        listed.add([demo.copyWith(name: 'Distribuidora Andina'), noRuc]);
        await settle();
        expect(
          writing(bloc).supplier,
          demo.copyWith(name: 'Distribuidora Andina'),
        );
        listed.add([noRuc]);
        await settle();
      },
      tearDown: () => listed.close(),
      verify: (bloc) {
        expect(writing(bloc).supplier, isNull);
        expect(writing(bloc).suppliers, [noRuc]);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'a supplier the administrator registers on the purchase is chosen '
      'before the list holds it, stays chosen through a list that does not '
      'hold it yet, and then follows the list',
      build: admin,
      setUp: () {
        controlledSuppliers();
        when(() => saveSupplier(any())).thenAnswer((_) async => Success(saved));
      },
      act: (bloc) async {
        await open(bloc);
        listed.add([demo, noRuc]);
        await settle();
        submit(bloc);
        await settle();
        expect(writing(bloc).supplier, saved);
        expect(writing(bloc).savingSupplier, isFalse);
        expect(writing(bloc).supplierError, isNull);
        // A list read before the save committed.
        listed.add([demo, noRuc]);
        await settle();
        expect(writing(bloc).supplier, saved);
        listed.add([saved.copyWith(name: 'Bebidas Andinas SAC'), demo, noRuc]);
        await settle();
        expect(
          writing(bloc).supplier,
          saved.copyWith(name: 'Bebidas Andinas SAC'),
        );
        listed.add([demo, noRuc]);
        await settle();
      },
      tearDown: () => listed.close(),
      verify: (bloc) {
        expect(writing(bloc).supplier, isNull);
        final params =
            verify(() => saveSupplier(captureAny())).captured.single
                as SaveSupplierParams;
        expect(
          params,
          const SaveSupplierParams(
            id: null,
            name: 'Bebidas Andinas',
            ruc: '',
            phone: '',
            notes: '',
          ),
        );
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'BR-127: a supplier refused says why, and chooses nothing',
      build: admin,
      setUp: () => when(() => saveSupplier(any())).thenAnswer(
        (_) async => const Error(
          AppError.business(
            message: 'Ya hay un proveedor llamado Bebidas Andinas.',
            code: 'BR-127',
            context: 'saveSupplier',
          ),
        ),
      ),
      act: (bloc) async {
        await open(bloc);
        choose(bloc, 'supplier-1');
        submit(bloc);
        await settle();
      },
      verify: (bloc) {
        final state = writing(bloc);
        expect(
          state.supplierError,
          'Ya hay un proveedor llamado Bebidas Andinas.',
        );
        expect(state.savingSupplier, isFalse);
        expect(state.supplier, demo);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'no supplier is registered while the purchase is being recorded',
      build: admin,
      setUp: () {
        final pending = Completer<Result<RecordedPurchase, AppError>>();
        when(() => recordPurchase(any())).thenAnswer((_) => pending.future);
      },
      act: (bloc) async {
        await open(bloc);
        addRum(bloc, key: 0);
        bloc.add(const PurchaseEvent.recordRequested());
        await settle();
        submit(bloc);
        await settle();
      },
      verify: (bloc) => verifyNever(() => saveSupplier(any())),
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'BR-113: the assistant registers no supplier',
      build: assistant,
      act: (bloc) async {
        await authorize(bloc);
        submit(bloc);
        await settle();
      },
      verify: (bloc) => verifyNever(() => saveSupplier(any())),
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'suppliers that cannot be read leave the purchase as it is, with only '
      '"Sin proveedor", and it still records with none',
      build: admin,
      setUp: controlledSuppliers,
      act: (bloc) async {
        await open(bloc);
        listed.add([demo, noRuc]);
        await settle();
        addRum(bloc, key: 0);
        choose(bloc, 'supplier-1');
        await settle();
        listed.addError(Exception('disk'));
        await settle();
        final state = writing(bloc);
        expect(state.suppliersFailed, isTrue);
        expect(state.suppliers, isEmpty);
        expect(state.supplier, isNull);
        expect(state.lines, hasLength(1));
        bloc.add(const PurchaseEvent.recordRequested());
        await settle();
      },
      tearDown: () => listed.close(),
      verify: (bloc) {
        final params =
            verify(() => recordPurchase(captureAny())).captured.single
                as RecordPurchaseParams;
        expect(params.supplierId, isNull);
        expect(bloc.state, const PurchaseState.recorded(recorded));
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'suppliers read again after a failure are listed, and the failure '
      'is no longer shown',
      build: admin,
      setUp: controlledSuppliers,
      act: (bloc) async {
        await open(bloc);
        listed.addError(Exception('disk'));
        await settle();
        listed.add([demo]);
        await settle();
      },
      tearDown: () => listed.close(),
      verify: (bloc) {
        expect(writing(bloc).suppliersFailed, isFalse);
        expect(writing(bloc).suppliers, [demo]);
      },
    );
  });

  group('the empties handed to the supplier — BR-32, BR-33', () {
    const crateLinks = {'bottle': 12, 'crate': 1};

    // 30 bottles and 4 crates of empties in the store.
    final bottle = buildPurchasableProduct(
      id: 'bottle',
      name: 'Botella 650ml retornable',
      currentStock: 30,
      packagings: [
        buildPurchasablePackaging(
          id: 'bottle-unit',
          barcode: '444444',
          isPurchaseType: false,
          price: 50,
        ),
      ],
    );
    final plasticCrate = buildPurchasableProduct(
      id: 'crate',
      name: 'Jaba plástica x12',
      currentStock: 4,
      packagings: [
        buildPurchasablePackaging(
          id: 'crate-unit',
          barcode: '555555',
          isPurchaseType: false,
          price: 1000,
        ),
      ],
    );
    PurchasableProduct beer({Map<String, int> links = crateLinks}) =>
        pilsen.copyWith(
          packagings: [
            for (final packaging in pilsen.packagings)
              packaging.id == 'pilsen-crate'
                  ? packaging.copyWith(returnables: links)
                  : packaging,
          ],
        );
    final returnableCatalog = [beer(), rum, bottle, plasticCrate];

    late StreamController<List<PurchasableProduct>> products;

    setUp(() {
      products = StreamController<List<PurchasableProduct>>();
      when(repository.watchPurchasableProducts)
          .thenAnswer((_) => products.stream);
      products.add(returnableCatalog);
    });

    tearDown(() => products.close());

    /// A line of [packs] crates of Pilsen at S/ 30.00, as line [key].
    void addCrates(PurchaseBloc bloc, {required int key, String packs = '5'}) {
      scan(bloc, '111111');
      bloc
        ..add(
          PurchaseEvent.linePackagingChosen(
            key: key,
            packagingId: 'pilsen-crate',
          ),
        )
        ..add(PurchaseEvent.linePacksChanged(key: key, text: packs))
        ..add(PurchaseEvent.lineCostChanged(key: key, text: '30'));
    }

    void type(PurchaseBloc bloc, String returnableId, String text) => bloc.add(
      PurchaseEvent.handedCountChanged(
        returnableProductId: returnableId,
        text: text,
      ),
    );

    /// Each row as (returnable, carried, text, count).
    List<(String, int, String, int)> rows(PurchaseBloc bloc) => [
      for (final row in writing(bloc).handedRows)
        (row.productId, row.carried, row.text, row.count),
    ];

    RecordPurchaseParams sent() =>
        verify(() => recordPurchase(captureAny())).captured.single
            as RecordPurchaseParams;

    blocTest<PurchaseBloc, PurchaseState>(
      'a count follows "Llegaron" until she types; then it keeps her number, '
      'and an empty field counts as 0',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        addCrates(bloc, key: 0);
        await settle();
        expect(rows(bloc), [('bottle', 60, '60', 60), ('crate', 5, '5', 5)]);
        type(bloc, 'bottle', '40');
        bloc.add(const PurchaseEvent.linePacksChanged(key: 0, text: '6'));
        await settle();
        expect(rows(bloc), [('bottle', 72, '40', 40), ('crate', 6, '6', 6)]);
        type(bloc, 'bottle', '');
      },
      verify: (bloc) {
        expect(rows(bloc).first, ('bottle', 72, '', 0));
        expect(writing(bloc).hasErrors, isFalse);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'a line with no rows carried shows none, and the cost does not matter',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        addRum(bloc, key: 0);
        scan(bloc, '111111');
        bloc.add(
          const PurchaseEvent.linePackagingChosen(
            key: 1,
            packagingId: 'pilsen-crate',
          ),
        );
        await settle();
        expect(writing(bloc).handedRows, isEmpty);
        bloc.add(const PurchaseEvent.linePacksChanged(key: 1, text: '1'));
      },
      verify: (bloc) {
        expect(rows(bloc), [('bottle', 12, '12', 12), ('crate', 1, '1', 1)]);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'a count left over "Llegaron" when the packs go down blocks recording, '
      'which then only shows it',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        addCrates(bloc, key: 0);
        type(bloc, 'bottle', '60');
        bloc.add(const PurchaseEvent.linePacksChanged(key: 0, text: '2'));
        await settle();
        expect(writing(bloc).hasErrors, isTrue);
        expect(writing(bloc).handedRows.first.error, isNull);
        bloc.add(const PurchaseEvent.recordRequested());
      },
      verify: (bloc) {
        verifyNever(() => recordPurchase(any()));
        final state = writing(bloc);
        expect(state.showErrors, isTrue);
        expect(state.handedRows.first.error, 'No puedes entregar más de 24.');
        expect(state.handedRows.last.error, isNull);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'BR-23: a count over the stock warns as she types, and never blocks; '
      'a count of 0 never warns',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        addCrates(bloc, key: 0);
        await settle();
        // 60 bottles over the 30 in the store; 5 crates over the 4.
        expect(writing(bloc).handedRows.map((row) => row.warning), [
          'Hay 30 en la tienda. Quedará en -30.',
          'Hay 4 en la tienda. Quedará en -1.',
        ]);
        type(bloc, 'bottle', '30');
        type(bloc, 'crate', '0');
        await settle();
        expect(writing(bloc).handedRows.map((row) => row.warning), [
          null,
          null,
        ]);
        type(bloc, 'bottle', '31');
        bloc.add(const PurchaseEvent.recordRequested());
        await settle();
      },
      verify: (bloc) {
        expect(sent().handedReturnables.first.count, 31);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'BR-23: the stock compared with adds what the lines bring of the '
      'returnable itself',
      build: admin,
      setUp: () => products.add([
        beer(),
        bottle.copyWith(
          currentStock: -5,
          packagings: [bottle.packagings.single.copyWith(isPurchaseType: true)],
        ),
        plasticCrate,
      ]),
      act: (bloc) async {
        await open(bloc);
        addCrates(bloc, key: 0, packs: '1');
        scan(bloc, '444444');
        bloc.add(const PurchaseEvent.linePacksChanged(key: 1, text: '10'));
        await settle();
        // −5 on hand and 10 bought: 5, under the 12 carried.
        expect(
          writing(bloc).handedRows.first.warning,
          'Hay 5 en la tienda. Quedará en -7.',
        );
        type(bloc, 'bottle', '0');
      },
      verify: (bloc) => expect(writing(bloc).handedRows.first.warning, isNull),
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'removing the only line that carried a returnable forgets its count; '
      'added again, it follows "Llegaron"',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        addCrates(bloc, key: 0);
        type(bloc, 'bottle', '7');
        bloc.add(const PurchaseEvent.lineRemoved(0));
        await settle();
        expect(writing(bloc).handedRows, isEmpty);
        expect(writing(bloc).handedTexts, isEmpty);
        addCrates(bloc, key: 1, packs: '2');
      },
      verify: (bloc) {
        expect(rows(bloc), [('bottle', 24, '24', 24), ('crate', 2, '2', 2)]);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'packs emptied hide the rows and forget their counts',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        addCrates(bloc, key: 0);
        type(bloc, 'crate', '3');
        bloc
          ..add(const PurchaseEvent.linePacksChanged(key: 0, text: ''))
          ..add(const PurchaseEvent.linePacksChanged(key: 0, text: '5'));
      },
      verify: (bloc) {
        expect(rows(bloc), [('bottle', 60, '60', 60), ('crate', 5, '5', 5)]);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      '"No entregué ninguno" sets every row to 0, as typed; "Entregué todos" '
      'puts every row back to following "Llegaron"',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        addCrates(bloc, key: 0);
        type(bloc, 'bottle', '10');
        bloc.add(const PurchaseEvent.noneHandedChosen());
        await settle();
        expect(rows(bloc), [('bottle', 60, '0', 0), ('crate', 5, '0', 0)]);
        bloc
          ..add(const PurchaseEvent.linePacksChanged(key: 0, text: '6'))
          ..add(const PurchaseEvent.allHandedChosen())
          ..add(const PurchaseEvent.linePacksChanged(key: 0, text: '7'));
      },
      verify: (bloc) {
        expect(rows(bloc), [('bottle', 84, '84', 84), ('crate', 7, '7', 7)]);
        expect(writing(bloc).handedTexts, isEmpty);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'nothing changes the counts while the purchase is being recorded',
      build: admin,
      setUp: () {
        final pending = Completer<Result<RecordedPurchase, AppError>>();
        when(() => recordPurchase(any())).thenAnswer((_) => pending.future);
      },
      act: (bloc) async {
        await open(bloc);
        addCrates(bloc, key: 0);
        type(bloc, 'bottle', '10');
        bloc.add(const PurchaseEvent.recordRequested());
        await settle();
        type(bloc, 'bottle', '20');
        bloc
          ..add(const PurchaseEvent.allHandedChosen())
          ..add(const PurchaseEvent.noneHandedChosen());
        await settle();
      },
      verify: (bloc) {
        expect(writing(bloc).recording, isTrue);
        expect(writing(bloc).handedTexts, {'bottle': '10'});
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'recording passes every row, those at 0 included, with what the lines '
      'carried',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        addCrates(bloc, key: 0);
        addRum(bloc, key: 1);
        type(bloc, 'crate', '0');
        bloc.add(const PurchaseEvent.recordRequested());
        await settle();
      },
      verify: (bloc) {
        expect(sent().handedReturnables, const [
          HandedReturnable(
            returnableProductId: 'bottle',
            carried: 60,
            count: 60,
          ),
          HandedReturnable(returnableProductId: 'crate', carried: 5, count: 0),
        ]);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'a purchase whose lines carry no returnable passes no row',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        addRum(bloc, key: 0);
        bloc.add(const PurchaseEvent.recordRequested());
        await settle();
      },
      verify: (bloc) => expect(sent().handedReturnables, isEmpty),
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'BR-06: a refusal keeps the counts as she typed them',
      build: admin,
      setUp: () => when(() => recordPurchase(any())).thenAnswer(
        (_) async => const Error(
          AppError.business(
            message: PurchasesStrings.handedChanged,
            code: 'BR-06',
            context: 'recordPurchase',
          ),
        ),
      ),
      act: (bloc) async {
        await open(bloc);
        addCrates(bloc, key: 0);
        type(bloc, 'bottle', '48');
        bloc.add(const PurchaseEvent.recordRequested());
        await settle();
      },
      verify: (bloc) {
        final state = writing(bloc);
        expect(state.message, PurchasesStrings.handedChanged);
        expect(state.handedTexts, {'bottle': '48'});
        expect(state.lines, hasLength(1));
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'BR-115: "Descartar compra" and "Nueva compra" start without counts',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        addCrates(bloc, key: 0);
        type(bloc, 'bottle', '10');
        bloc.add(const PurchaseEvent.discarded());
        await settle();
        expect(writing(bloc).handedTexts, isEmpty);
        addCrates(bloc, key: 1);
        type(bloc, 'bottle', '10');
        bloc.add(const PurchaseEvent.recordRequested());
        await settle();
        bloc.add(const PurchaseEvent.newPurchaseStarted());
        await settle();
        expect(writing(bloc).handedTexts, isEmpty);
        addCrates(bloc, key: 2, packs: '1');
      },
      verify: (bloc) {
        expect(rows(bloc), [('bottle', 12, '12', 12), ('crate', 1, '1', 1)]);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'ADR-0022: a link removed from the catalog drops its row and its count',
      build: admin,
      act: (bloc) async {
        await open(bloc);
        addCrates(bloc, key: 0);
        type(bloc, 'crate', '2');
        type(bloc, 'bottle', '50');
        await settle();
        products.add([
          beer(links: const {'bottle': 12}),
          rum,
          bottle,
          plasticCrate,
        ]);
        await settle();
        expect(rows(bloc), [('bottle', 60, '50', 50)]);
        expect(writing(bloc).handedTexts, {'bottle': '50'});
        products.add(returnableCatalog);
        await settle();
      },
      verify: (bloc) {
        expect(rows(bloc), [('bottle', 60, '50', 50), ('crate', 5, '5', 5)]);
      },
    );

    blocTest<PurchaseBloc, PurchaseState>(
      'BR-115: the assistant authorized for the purchase types the counts, '
      'and they are recorded',
      build: assistant,
      act: (bloc) async {
        await authorize(bloc);
        addCrates(bloc, key: 0);
        type(bloc, 'bottle', '36');
        bloc.add(const PurchaseEvent.recordRequested());
        await settle();
      },
      verify: (bloc) {
        final params = sent();
        expect(params.authorization, authorization);
        expect(params.handedReturnables.first.count, 36);
      },
    );
  });
}
