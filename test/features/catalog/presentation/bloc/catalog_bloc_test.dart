import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/inventory/stock_exit_type.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/core/utils/submission.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/record_stock_exit_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/record_stocktake_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/set_product_active_usecase.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/catalog_fixtures.dart';
import '../../../../support/license_mocks.dart';
import '../../../../support/user_fixtures.dart';

class _MockCatalogRepository extends Mock implements CatalogRepository {}

void main() {
  late _MockCatalogRepository repository;

  final pilsen = buildEntry(
    product: buildProduct(id: 'p-pilsen', name: 'Cerveza Pilsen 650ml'),
    packagings: [buildPackaging(id: 'k1', barcode: '7750182001019')],
  );
  final cusquena = buildEntry(
    product: buildProduct(id: 'p-cusquena', name: 'Cerveza Cusqueña 620ml'),
    packagings: [buildPackaging(id: 'k2', barcode: '7750182003013')],
  );

  setUp(() {
    repository = _MockCatalogRepository();
    when(() => repository.watchCatalog())
        .thenAnswer((_) => Stream.value([pilsen, cusquena]));
    when(() => repository.watchCategories())
        .thenAnswer((_) => Stream.value(const <Category>[]));
  });

  CatalogBloc build() => CatalogBloc(
    repository,
    SetProductActiveUseCase(repository, signedInAdmin()),
    RecordStocktakeUseCase(repository, signedInAdmin()),
    RecordStockExitUseCase(repository, signedInAdmin(), FakeLicensing()),
  );

  /// Opens the BLoC and waits for the catalog to arrive, so each case below
  /// starts from a ready screen.
  Future<void> open(CatalogBloc bloc) async {
    bloc.add(const CatalogEvent.opened());
    await Future<void>.delayed(Duration.zero);
  }

  group('categoriesUpdated', () {
    final beer = buildCategory(id: 'cat-1', name: 'Cerveza');

    blocTest<CatalogBloc, CatalogState>(
      'should carry the categories into ready, whichever stream arrives first',
      build: () {
        when(() => repository.watchCategories())
            .thenAnswer((_) => Stream.value([beer]));
        return build();
      },
      act: open,
      verify: (bloc) {
        // The two streams race on open. Categories arriving before the
        // products must not be lost when the products land.
        expect(bloc.state.allCategories, [beer]);
        expect(bloc.state.categoryNameOf('cat-1'), 'Cerveza');
      },
    );

    test('should name an unknown category with an empty cell, not a guess', () {
      // Act & Assert
      expect(
        CatalogState.ready(products: [pilsen]).categoryNameOf('cat-x'),
        '',
      );
    });
  });

  group('filterSelected', () {
    final lowStock = buildEntry(
      product: buildProduct(
        id: 'p-low',
        name: 'Pisco Quebranta',
        categoryId: 'cat-2',
        currentStock: 2,
        reorderLevel: 6,
      ),
    );
    final inactive = buildEntry(
      product: buildProduct(id: 'p-off', name: 'Ron Cartavio', isActive: false),
    );

    CatalogState withAll(CatalogFilter filter) => CatalogState.ready(
      products: [pilsen, lowStock, inactive],
      filter: filter,
    );

    test('should show one category', () {
      // Act & Assert
      expect(withAll(const CatalogFilter.category('cat-2')).visibleProducts, [
        lowStock,
      ]);
    });

    test('BR-64: should show what needs restocking, inactive excluded', () {
      // Act & Assert — an inactive product is not on the shelf to restock.
      expect(withAll(const CatalogFilter.restock()).visibleProducts, [
        lowStock,
      ]);
    });

    test('should show the inactive products', () {
      // Act & Assert
      expect(withAll(const CatalogFilter.inactive()).visibleProducts, [
        inactive,
      ]);
    });

    test('should count the catalog, not the search', () {
      // Arrange
      final state = CatalogState.ready(
        products: [pilsen, lowStock, inactive],
        searchTerm: 'pisco',
      );

      // Act & Assert — "Cerveza · 2" is how many the store carries.
      expect(state.countFor(const CatalogFilter.category('cat-1')), 2);
      expect(state.visibleProducts, [lowStock]);
    });

    blocTest<CatalogBloc, CatalogState>(
      'should apply the chip on top of the search term',
      build: build,
      act: (bloc) async {
        await open(bloc);
        bloc
          ..add(const CatalogEvent.searchTermEntered('cerveza'))
          ..add(const CatalogEvent.filterSelected(CatalogFilter.restock()));
      },
      skip: 2,
      expect: () => [
        isA<CatalogReady>()
            .having(
              (state) => state.filter,
              'filter',
              const CatalogFilter.restock(),
            )
            .having((state) => state.currentSearchTerm, 'term', 'cerveza')
            .having((state) => state.visibleProducts, 'visible', isEmpty),
      ],
    );
  });

  group('pending review filter (BR-114)', () {
    final pending = buildEntry(
      product: buildProduct(
        id: 'p-new',
        name: 'Ron nuevo',
        pendingReview: true,
      ),
    );
    final otherPending = buildEntry(
      product: buildProduct(
        id: 'p-new-2',
        name: 'Vino nuevo',
        pendingReview: true,
      ),
    );
    final inactivePending = buildEntry(
      product: buildProduct(
        id: 'p-off-new',
        name: 'Pisco nuevo',
        isActive: false,
        pendingReview: true,
      ),
    );

    CatalogState pendingState({String searchTerm = ''}) => CatalogState.ready(
      products: [pilsen, pending, inactivePending, otherPending],
      filter: const CatalogFilter.pendingReview(),
      searchTerm: searchTerm,
    );

    test('should admit only active products pending review', () {
      // Act & Assert — a reviewed one and a deactivated one stay out.
      expect(pendingState().visibleProducts, [pending, otherPending]);
    });

    test('should combine with the search term', () {
      // Act & Assert
      expect(pendingState(searchTerm: 'vino').visibleProducts, [otherPending]);
      expect(pendingState(searchTerm: 'pilsen').visibleProducts, isEmpty);
    });

    test('BR-114: should count with an empty search whatever is typed', () {
      // Act & Assert
      expect(
        pendingState(searchTerm: 'vino')
            .countFor(const CatalogFilter.pendingReview()),
        2,
      );
    });

    blocTest<CatalogBloc, CatalogState>(
      'ADR-0038: a barcode lookup from this filter should go back to all',
      build: () {
        when(() => repository.watchCatalog())
            .thenAnswer((_) => Stream.value([pilsen, pending]));
        when(() => repository.findByBarcode(any()))
            .thenAnswer((_) async => Success(pilsen));
        return build();
      },
      act: (bloc) async {
        await open(bloc);
        bloc
          ..add(
            const CatalogEvent.filterSelected(CatalogFilter.pendingReview()),
          )
          ..add(const CatalogEvent.barcodeSubmitted('7750182001019'));
      },
      skip: 2,
      expect: () => [
        isA<CatalogReady>()
            .having(
              (state) => state.filter,
              'filter',
              const CatalogFilter.all(),
            )
            .having((state) => state.selectedEntry, 'selected', pilsen),
      ],
    );

    group('the selection follows what the pane shows', () {
      late StreamController<List<ProductWithPackagings>> catalog;

      setUp(() {
        catalog = StreamController<List<ProductWithPackagings>>();
        addTearDown(catalog.close);
        when(() => repository.watchCatalog()).thenAnswer((_) => catalog.stream);
      });

      /// The "Por revisar" chip with the second of its products selected.
      Future<void> selectSecond(
        CatalogBloc bloc,
        List<ProductWithPackagings> products,
      ) async {
        await open(bloc);
        catalog.add(products);
        await Future<void>.delayed(Duration.zero);
        bloc
          ..add(
            const CatalogEvent.filterSelected(CatalogFilter.pendingReview()),
          )
          ..add(const CatalogEvent.productSelected('p-new-2'));
        await Future<void>.delayed(Duration.zero);
      }

      blocTest<CatalogBloc, CatalogState>(
        'BR-114: after a save takes it out of the filter, "Todas" should stay '
        'on the product the pane fell back to',
        build: build,
        act: (bloc) async {
          await selectSecond(bloc, [pilsen, pending, otherPending]);
          final reviewed = otherPending.copyWith(
            product: otherPending.product.copyWith(pendingReview: false),
          );
          catalog.add([pilsen, pending, reviewed]);
          await Future<void>.delayed(Duration.zero);
          bloc.add(const CatalogEvent.filterSelected(CatalogFilter.all()));
        },
        verify: (bloc) => expect(bloc.state.selectedEntry, pending),
      );

      blocTest<CatalogBloc, CatalogState>(
        'BR-114: after deactivating it from "Por revisar", "Inactivos" should '
        'show its first row, not the deactivated product',
        build: () {
          when(() => repository.setProductActive('p-new-2', isActive: false))
              .thenAnswer((_) async => const Success(null));
          return build();
        },
        act: (bloc) async {
          await selectSecond(bloc, [inactivePending, pending, otherPending]);
          bloc.add(const CatalogEvent.productActiveToggled('p-new-2', false));
          await Future<void>.delayed(Duration.zero);
          catalog.add([
            inactivePending,
            pending,
            otherPending.copyWith(
              product: otherPending.product.copyWith(isActive: false),
            ),
          ]);
          await Future<void>.delayed(Duration.zero);
          bloc.add(const CatalogEvent.filterSelected(CatalogFilter.inactive()));
        },
        verify: (bloc) => expect(bloc.state.selectedEntry, inactivePending),
      );
    });
  });

  group('selection', () {
    test('should show the first visible row when nothing is selected', () {
      // Act & Assert — the pane is never empty while the table is not.
      expect(
        CatalogState.ready(products: [pilsen, cusquena]).selectedEntry,
        pilsen,
      );
    });

    test(
      'should fall back to the first row when the selection is filtered out',
      () {
        // Arrange
        final state = CatalogState.ready(
          products: [pilsen, cusquena],
          searchTerm: 'cusquena',
          selectedProductId: 'p-pilsen',
        );

        // Act & Assert
        expect(state.selectedEntry, cusquena);
      },
    );

    blocTest<CatalogBloc, CatalogState>(
      'should select the row she clicked',
      build: build,
      act: (bloc) async {
        await open(bloc);
        bloc.add(const CatalogEvent.productSelected('p-cusquena'));
      },
      skip: 1,
      expect: () => [
        isA<CatalogReady>().having(
          (state) => state.selectedEntry,
          'selected',
          cusquena,
        ),
      ],
    );

    blocTest<CatalogBloc, CatalogState>(
      'should move down with ↓ and stop at the last row',
      build: build,
      act: (bloc) async {
        await open(bloc);
        bloc
          ..add(const CatalogEvent.selectionMoved(1))
          ..add(const CatalogEvent.selectionMoved(1));
      },
      skip: 1,
      // The second ↓ finds the selection already at the bottom and changes
      // nothing, so it emits nothing.
      expect: () => [
        isA<CatalogReady>().having(
          (state) => state.selectedProductId,
          'selected',
          'p-cusquena',
        ),
      ],
    );

    blocTest<CatalogBloc, CatalogState>(
      'should move up with ↑ and stop at the first row',
      build: build,
      act: (bloc) async {
        await open(bloc);
        bloc
          ..add(const CatalogEvent.productSelected('p-cusquena'))
          ..add(const CatalogEvent.selectionMoved(-1))
          ..add(const CatalogEvent.selectionMoved(-1));
      },
      skip: 2,
      expect: () => [
        isA<CatalogReady>().having(
          (state) => state.selectedProductId,
          'selected',
          'p-pilsen',
        ),
      ],
    );

    blocTest<CatalogBloc, CatalogState>(
      'should keep the selection when the stream re-emits',
      build: build,
      act: (bloc) async {
        await open(bloc);
        bloc
          ..add(const CatalogEvent.productSelected('p-cusquena'))
          ..add(CatalogEvent.catalogUpdated([pilsen, cusquena, pilsen]));
      },
      skip: 2,
      expect: () => [
        isA<CatalogReady>().having(
          (state) => state.selectedProductId,
          'selected',
          'p-cusquena',
        ),
      ],
    );

    blocTest<CatalogBloc, CatalogState>(
      'should follow the row the pane shows when a term hides the selection, '
      'so clearing it does not jump back — PR #3 review S4',
      build: build,
      act: (bloc) async {
        await open(bloc);
        bloc
          ..add(const CatalogEvent.productSelected('p-pilsen'))
          ..add(const CatalogEvent.searchTermEntered('cusquena'))
          ..add(const CatalogEvent.searchTermEntered(''));
      },
      verify: (bloc) {
        expect(bloc.state.currentSelectedProductId, 'p-cusquena');
        expect(bloc.state.selectedEntry, cusquena);
      },
    );

    blocTest<CatalogBloc, CatalogState>(
      'should keep the selection while a chip shows nothing at all',
      build: build,
      act: (bloc) async {
        await open(bloc);
        bloc
          ..add(const CatalogEvent.productSelected('p-cusquena'))
          // Neither product is inactive: an empty table, nothing to follow.
          ..add(const CatalogEvent.filterSelected(CatalogFilter.inactive()))
          ..add(const CatalogEvent.filterSelected(CatalogFilter.all()));
      },
      verify: (bloc) {
        expect(bloc.state.currentSelectedProductId, 'p-cusquena');
      },
    );
  });

  group('opened', () {
    blocTest<CatalogBloc, CatalogState>(
      'should move from loading to ready when the stream emits',
      build: build,
      act: (bloc) => bloc.add(const CatalogEvent.opened()),
      expect: () => [
        isA<CatalogReady>().having((state) => state.products, 'products', [
          pilsen,
          cusquena,
        ]),
      ],
      verify: (_) {
        // Subscribed once. There is no reload event anywhere in this BLoC and
        // that is ADR-0022 working: the stream re-emits on its own.
        verify(() => repository.watchCatalog()).called(1);
      },
    );

    blocTest<CatalogBloc, CatalogState>(
      'should start in loading, which is neither an error nor an empty catalog',
      build: build,
      verify: (bloc) {
        // Telling the three apart is most of what the sealed union is for.
        expect(bloc.state, isA<CatalogLoading>());
        expect(bloc.state.isCatalogEmpty, isFalse);
      },
    );
  });

  group('searchTermEntered', () {
    blocTest<CatalogBloc, CatalogState>(
      'BR-08: should filter in memory without touching the repository',
      build: build,
      act: (bloc) async {
        bloc.add(const CatalogEvent.opened());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const CatalogEvent.searchTermEntered('cusquena'));
      },
      skip: 1,
      expect: () => [
        isA<CatalogReady>().having(
          (state) => state.visibleProducts,
          'visibleProducts',
          [cusquena],
        ),
      ],
      verify: (_) {
        // A round trip per keystroke would be slower and no more correct with 50
        // to 70 products.
        verifyNever(() => repository.findByBarcode(any()));
      },
    );

    blocTest<CatalogBloc, CatalogState>(
      'should keep the whole catalog behind the filter',
      build: build,
      act: (bloc) async {
        bloc.add(const CatalogEvent.opened());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const CatalogEvent.searchTermEntered('cusquena'));
      },
      skip: 1,
      expect: () => [
        isA<CatalogReady>()
            .having((state) => state.products, 'products', [pilsen, cusquena])
            .having((state) => state.visibleProducts, 'visible', [cusquena]),
      ],
    );

    blocTest<CatalogBloc, CatalogState>(
      'should show everything again when the term is cleared',
      build: build,
      act: (bloc) async {
        bloc.add(const CatalogEvent.opened());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const CatalogEvent.searchTermEntered('cusquena'));
        bloc.add(const CatalogEvent.searchCleared());
      },
      skip: 2,
      expect: () => [
        isA<CatalogReady>()
            .having((state) => state.currentSearchTerm, 'searchTerm', '')
            .having((state) => state.visibleProducts, 'visible', [
              pilsen,
              cusquena,
            ]),
      ],
    );
  });

  group('barcodeSubmitted', () {
    blocTest<CatalogBloc, CatalogState>(
      'should drop a lookup she typed over while it ran — PR #3 review S5',
      build: () {
        final lookup = Completer<Result<ProductWithPackagings?, AppError>>();
        when(() => repository.findByBarcode('7750182003013')).thenAnswer((_) {
          Future<void>.delayed(
            const Duration(milliseconds: 5),
            () => lookup.complete(Success(cusquena)),
          );
          return lookup.future;
        });
        return build();
      },
      act: (bloc) async {
        await open(bloc);
        bloc.add(const CatalogEvent.barcodeSubmitted('7750182003013'));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const CatalogEvent.searchTermEntered('pil'));
      },
      wait: const Duration(milliseconds: 20),
      verify: (bloc) {
        final state = bloc.state as CatalogReady;
        expect(state.searchTerm, 'pil');
        expect(state.notice, isNull);
        expect(state.visibleProducts, [pilsen]);
      },
    );

    blocTest<CatalogBloc, CatalogState>(
      'BR-04: should select the product the barcode identifies',
      build: () {
        when(() => repository.findByBarcode('7750182003013'))
            .thenAnswer((_) async => Success(cusquena));
        return build();
      },
      act: (bloc) async {
        bloc.add(const CatalogEvent.opened());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const CatalogEvent.barcodeSubmitted('7750182003013'));
      },
      skip: 1,
      expect: () => [
        isA<CatalogReady>()
            .having(
              (state) => state.selectedProductId,
              'selected',
              'p-cusquena',
            )
            // The list is not filtered down to one row: she scanned a code, so
            // the catalog stays visible with that product selected rather than
            // filtered by a number she never typed.
            .having((state) => state.visibleProducts, 'visible', [
              pilsen,
              cusquena,
            ]),
      ],
    );

    blocTest<CatalogBloc, CatalogState>(
      'should say which code was not found rather than show an empty list',
      build: () {
        when(() => repository.findByBarcode(any()))
            .thenAnswer((_) async => const Success(null));
        return build();
      },
      act: (bloc) async {
        bloc.add(const CatalogEvent.opened());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const CatalogEvent.barcodeSubmitted('0000000000000'));
      },
      skip: 1,
      expect: () => [
        isA<CatalogReady>()
            .having(
              (state) => state.notice,
              'notice',
              contains('0000000000000'),
            )
            .having((state) => state.selectedProductId, 'selected', isNull)
            // "No product has this code" and "nothing matches what you typed"
            // are different sentences and she gets the right one.
            .having((state) => state.visibleProducts, 'visible', isNotEmpty),
      ],
    );

    blocTest<CatalogBloc, CatalogState>(
      'should ignore an empty submission',
      build: build,
      act: (bloc) async {
        bloc.add(const CatalogEvent.opened());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const CatalogEvent.barcodeSubmitted('   '));
      },
      skip: 1,
      expect: () => <CatalogState>[],
      verify: (_) => verifyNever(() => repository.findByBarcode(any())),
    );

    blocTest<CatalogBloc, CatalogState>(
      'ADR-0002 rule 5: should keep the products on screen when the lookup fails',
      build: () {
        when(() => repository.findByBarcode(any())).thenAnswer(
          (_) async => const Error(
            AppError.persistence(
              message: 'La base de datos está ocupada.',
              code: '5',
              context: 'findByBarcode',
            ),
          ),
        );
        return build();
      },
      act: (bloc) async {
        bloc.add(const CatalogEvent.opened());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const CatalogEvent.barcodeSubmitted('7750182001019'));
      },
      skip: 1,
      expect: () => [
        isA<CatalogFailure>()
            // The screen keeps what it had. At a counter with customers waiting,
            // a screen that blanks is worse than a screen with a warning on it.
            .having((state) => state.products, 'products', [pilsen, cusquena])
            // The UI receives an already-resolved String, never the AppError
            // itself (ADR-0002 rule 6).
            .having(
              (state) => state.message,
              'message',
              'La base de datos está ocupada.',
            ),
      ],
    );

    blocTest<CatalogBloc, CatalogState>(
      'should clear the name filter, because Enter means look this code up',
      build: () {
        when(() => repository.findByBarcode(any())).thenAnswer(
          (_) async => const Error(
            AppError.persistence(message: 'x', code: null, context: null),
          ),
        );
        return build();
      },
      act: (bloc) async {
        bloc.add(const CatalogEvent.opened());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const CatalogEvent.searchTermEntered('cusquena'));
        bloc.add(const CatalogEvent.barcodeSubmitted('7750182001019'));
      },
      skip: 2,
      expect: () => [
        // Leaving `cusquena` applied would hide the whole catalog behind a filter
        // she did not mean as one, on top of the failure she now has to read.
        isA<CatalogFailure>()
            .having((state) => state.currentSearchTerm, 'searchTerm', '')
            .having((state) => state.visibleProducts, 'visible', [
              pilsen,
              cusquena,
            ]),
      ],
    );
  });

  group('catalogUpdated', () {
    blocTest<CatalogBloc, CatalogState>(
      'should keep the search term when the stream re-emits',
      build: () {
        final controller = StreamController<List<ProductWithPackagings>>();
        when(() => repository.watchCatalog())
            .thenAnswer((_) => controller.stream);
        addTearDown(controller.close);
        _controller = controller;
        return build();
      },
      act: (bloc) async {
        bloc.add(const CatalogEvent.opened());
        await Future<void>.delayed(Duration.zero);
        _controller!.add([pilsen, cusquena]);
        await Future<void>.delayed(Duration.zero);
        bloc.add(const CatalogEvent.searchTermEntered('cusquena'));
        await Future<void>.delayed(Duration.zero);
        // A stock movement elsewhere in the app, which is what a re-emission
        // normally is.
        _controller!.add([
          buildEntry(
            product: buildProduct(
              id: 'p-pilsen',
              name: 'Cerveza Pilsen 650ml',
              currentStock: 40,
            ),
            packagings: [buildPackaging(id: 'k1', barcode: '7750182001019')],
          ),
          cusquena,
        ]);
      },
      skip: 2,
      expect: () => [
        // A stock change elsewhere must not wipe what she is in the middle of
        // typing.
        isA<CatalogReady>()
            .having(
              (state) => state.currentSearchTerm,
              'searchTerm',
              'cusquena',
            )
            .having((state) => state.visibleProducts, 'visible', [cusquena]),
      ],
    );
  });

  group('creatableBarcode — BR-93 without Enter', () {
    CatalogState typed(String term) =>
        CatalogState.ready(products: [pilsen, cusquena], searchTerm: term);

    test('should offer a typed barcode that no product carries', () {
      // Act & Assert
      expect(typed('7750000000001').creatableBarcode, '7750000000001');
    });

    test('should ignore the spaces around what she typed', () {
      // Act & Assert
      expect(typed(' 7750000000001 ').creatableBarcode, '7750000000001');
    });

    test('should not offer a barcode some product already carries', () {
      // Act & Assert — the filter found it, the list shows it.
      expect(typed('7750182001019').creatableBarcode, isNull);
    });

    test('should not offer a name, even one that matches nothing', () {
      // Act & Assert
      expect(typed('pisco').creatableBarcode, isNull);
    });

    test('should not offer a number shorter than the shortest barcode', () {
      // Act & Assert — under 8 digits it is far likelier a price or a typo
      // than an EAN-8.
      expect(typed('1234567').creatableBarcode, isNull);
    });

    test('should not offer anything while loading or after a failure', () {
      // Act & Assert
      expect(const CatalogState.loading().creatableBarcode, isNull);
      expect(
        const CatalogState.failure(
          message: 'x',
          products: [],
          searchTerm: '7750000000001',
        ).creatableBarcode,
        isNull,
      );
    });
  });

  group('close', () {
    test(
      'should cancel the subscription so the stream stops feeding it',
      () async {
        // Arrange
        final controller = StreamController<List<ProductWithPackagings>>();
        when(() => repository.watchCatalog())
            .thenAnswer((_) => controller.stream);
        final bloc = build()..add(const CatalogEvent.opened());
        await Future<void>.delayed(Duration.zero);

        // Act
        await bloc.close();

        // Assert
        // BLoCs are factories (ADR-0005 rule 3), so a screen is built and torn down
        // repeatedly. A subscription that outlived its BLoC would leak one per visit.
        expect(controller.hasListener, isFalse);
        await controller.close();
      },
    );
  });

  group('stocktakeSubmitted (BR-65)', () {
    late StreamController<List<ProductWithPackagings>> catalog;

    ProductWithPackagings pilsenWith(int stock) =>
        pilsen.copyWith(product: pilsen.product.copyWith(currentStock: stock));

    setUp(() {
      catalog = StreamController<List<ProductWithPackagings>>();
      addTearDown(catalog.close);
      when(() => repository.watchCatalog()).thenAnswer((_) => catalog.stream);
    });

    Future<void> tick() => Future<void>.delayed(Duration.zero);

    Future<CatalogBloc> openWith(int stock) async {
      final bloc = build();
      addTearDown(bloc.close);
      await open(bloc);
      catalog.add([pilsenWith(stock), cusquena]);
      await tick();
      return bloc;
    }

    void answers(Result<int, AppError> result) =>
        when(() => repository.recordStocktake('p-pilsen', 30))
            .thenAnswer((_) async => result);

    Future<void> count(CatalogBloc bloc) async {
      bloc.add(
        const CatalogEvent.stocktakeSubmitted(
          'p-pilsen',
          'Cerveza Pilsen 650ml',
          30,
        ),
      );
      await tick();
    }

    String? noticeOf(CatalogBloc bloc) => switch (bloc.state) {
      CatalogReady(:final notice) => notice,
      _ => null,
    };

    final saved = AppStrings.replace(CatalogStrings.stocktakeSaved, {
      'name': 'Cerveza Pilsen 650ml',
      'count': '30',
    });

    test('should keep the notice when the stream re-emits after it, until the '
        'stock changes again', () async {
      // Arrange
      final bloc = await openWith(8);
      answers(const Success(22));

      // Act
      await count(bloc);
      catalog.add([pilsenWith(30), cusquena]);
      await tick();

      // Assert
      expect(noticeOf(bloc), saved);

      // Act: a sale.
      catalog.add([pilsenWith(29), cusquena]);
      await tick();

      // Assert
      expect(noticeOf(bloc), isNull);
    });

    test('should say the new stock when the stream re-emitted first', () async {
      // Arrange
      final bloc = await openWith(8);
      final saving = Completer<Result<int, AppError>>();
      when(() => repository.recordStocktake('p-pilsen', 30))
          .thenAnswer((_) => saving.future);
      await count(bloc);
      expect(bloc.state.isSavingCount, isTrue);

      // Act
      catalog.add([pilsenWith(30), cusquena]);
      await tick();
      expect(bloc.state.isSavingCount, isTrue);
      saving.complete(const Success(22));
      await tick();

      // Assert
      expect(noticeOf(bloc), saved);
      expect(bloc.state.isSavingCount, isFalse);
    });

    test('should still answer the dialog and say the count when the product '
        'left the list while it was saved', () async {
      // Arrange
      final bloc = await openWith(8);
      final saving = Completer<Result<int, AppError>>();
      when(() => repository.recordStocktake('p-pilsen', 30))
          .thenAnswer((_) => saving.future);
      await count(bloc);

      // Act — the list no longer has it when the count is saved.
      catalog.add([cusquena]);
      await tick();
      saving.complete(const Success(22));
      await tick();

      // Assert — the name is the one the dialog showed.
      expect(bloc.state.isSavingCount, isFalse);
      expect(noticeOf(bloc), saved);
    });

    test('should say there was no difference', () async {
      // Arrange
      final bloc = await openWith(30);
      answers(const Success(0));

      // Act
      await count(bloc);

      // Assert
      expect(
        noticeOf(bloc),
        'Sin diferencia: Cerveza Pilsen 650ml sigue con 30 unidades.',
      );
    });

    test('should expose a refusal without blanking the list', () async {
      // Arrange
      final bloc = await openWith(8);
      answers(
        const Error(
          AppError.business(message: 'No se pudo.', code: null, context: 'x'),
        ),
      );

      // Act
      await count(bloc);

      // Assert
      expect(bloc.state, isA<CatalogReady>());
      expect(bloc.state.countError, 'No se pudo.');
      expect(bloc.state.isSavingCount, isFalse);
      expect(bloc.state.allProducts, hasLength(2));
      expect(noticeOf(bloc), isNull);
    });
  });

  group('stockExitSubmitted (BR-62)', () {
    late StreamController<List<ProductWithPackagings>> catalog;

    ProductWithPackagings pilsenWith(int stock) =>
        pilsen.copyWith(product: pilsen.product.copyWith(currentStock: stock));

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
      catalog = StreamController<List<ProductWithPackagings>>();
      addTearDown(catalog.close);
      when(() => repository.watchCatalog()).thenAnswer((_) => catalog.stream);
    });

    Future<void> tick() => Future<void>.delayed(Duration.zero);

    Future<CatalogBloc> openWith(int stock) async {
      final bloc = build();
      addTearDown(bloc.close);
      await open(bloc);
      catalog.add([pilsenWith(stock), cusquena]);
      await tick();
      return bloc;
    }

    Future<void> record(
      CatalogBloc bloc, {
      StockExitType type = StockExitType.shrinkage,
      int units = 3,
      int? amount,
    }) async {
      bloc.add(
        CatalogEvent.stockExitSubmitted(
          productId: 'p-pilsen',
          productName: 'Cerveza Pilsen 650ml',
          type: type,
          units: units,
          reason: 'Se rompió',
          amount: amount,
        ),
      );
      await tick();
    }

    String? noticeOf(CatalogBloc bloc) => switch (bloc.state) {
      CatalogReady(:final notice) => notice,
      _ => null,
    };

    test('should say the stock the exit left, not one worked out from the '
        'list', () async {
      // Arrange: 8 on screen, and something else moved before it was saved.
      final bloc = await openWith(8);
      when(anyExit).thenAnswer((_) async => const Success(4));

      // Act
      await record(bloc);

      // Assert
      expect(
        noticeOf(bloc),
        'Salida registrada. Stock de Cerveza Pilsen 650ml: 4 unidades.',
      );
      expect(bloc.state.isSavingCount, isFalse);
      verify(
        () => repository.recordStockExit(
          productId: 'p-pilsen',
          type: StockExitType.shrinkage,
          units: 3,
          reason: 'Se rompió',
          amount: null,
          userId: 'user-admin',
        ),
      ).called(1);
    });

    test('BR-63: should add what entered the drawer when it was '
        'paid', () async {
      // Arrange
      final bloc = await openWith(8);
      when(anyExit).thenAnswer((_) async => const Success(5));

      // Act
      await record(bloc, type: StockExitType.externalWithdrawal, amount: 1250);

      // Assert
      expect(
        noticeOf(bloc),
        'Salida registrada. Stock de Cerveza Pilsen 650ml: 5 unidades. '
        'Entraron S/ 12.50 a la caja.',
      );
    });

    test('BR-63: should not say that cash entered with another type', () async {
      // Arrange
      final bloc = await openWith(8);
      when(anyExit).thenAnswer((_) async => const Success(5));

      // Act
      await record(bloc, type: StockExitType.ownUse, amount: 1250);

      // Assert
      expect(
        noticeOf(bloc),
        'Salida registrada. Stock de Cerveza Pilsen 650ml: 5 unidades.',
      );
    });

    test('BR-23: should say a negative stock as it is', () async {
      // Arrange
      final bloc = await openWith(0);
      when(anyExit).thenAnswer((_) async => const Success(-3));

      // Act
      await record(bloc);

      // Assert
      expect(
        noticeOf(bloc),
        'Salida registrada. Stock de Cerveza Pilsen 650ml: -3 unidades.',
      );
    });

    test('should keep the notice when the stream re-emits after it, until the '
        'stock changes again', () async {
      // Arrange
      final bloc = await openWith(8);
      when(anyExit).thenAnswer((_) async => const Success(5));

      // Act
      await record(bloc);
      catalog.add([pilsenWith(5), cusquena]);
      await tick();

      // Assert
      expect(noticeOf(bloc), startsWith('Salida registrada.'));

      // Act: a sale.
      catalog.add([pilsenWith(4), cusquena]);
      await tick();

      // Assert
      expect(noticeOf(bloc), isNull);
    });

    test('should expose a refusal without blanking the list', () async {
      // Arrange
      final bloc = await openWith(8);
      when(anyExit).thenAnswer(
        (_) async => const Error(
          AppError.business(
            message: CatalogStrings.stockExitNoOpenSession,
            code: 'BR-20',
            context: 'x',
          ),
        ),
      );

      // Act
      await record(bloc, type: StockExitType.externalWithdrawal, amount: 1250);

      // Assert
      expect(bloc.state, isA<CatalogReady>());
      expect(bloc.state.countError, CatalogStrings.stockExitNoOpenSession);
      expect(bloc.state.isSavingCount, isFalse);
      expect(bloc.state.allProducts, hasLength(2));
      expect(noticeOf(bloc), isNull);
    });
  });

  group('a save is ended only by its own answer (ADR-0039),', () {
    late Completer<Result<int, AppError>> saving;

    const refused = AppError.business(
      message: 'No se pudo.',
      code: null,
      context: 'x',
    );

    /// The two saves whose dialogs wait for the same state.
    final saves = <String, CatalogEvent>{
      'a count': const CatalogEvent.stocktakeSubmitted(
        'p-pilsen',
        'Cerveza Pilsen 650ml',
        30,
      ),
      'a stock exit': const CatalogEvent.stockExitSubmitted(
        productId: 'p-pilsen',
        productName: 'Cerveza Pilsen 650ml',
        type: StockExitType.shrinkage,
        units: 3,
        reason: 'Se rompió',
        amount: null,
      ),
    };

    /// What can end on the catalog behind the dialog, with what sets it up.
    final others = <String, (void Function(), CatalogEvent)>{
      'a barcode found': (
        () =>
            when(() => repository.findByBarcode(any()))
                .thenAnswer((_) async => Success(cusquena)),
        const CatalogEvent.barcodeSubmitted('7750182003013'),
      ),
      'a barcode not found': (
        () =>
            when(() => repository.findByBarcode(any()))
                .thenAnswer((_) async => const Success(null)),
        const CatalogEvent.barcodeSubmitted('0000000000000'),
      ),
      'a lookup that fails': (
        () =>
            when(() => repository.findByBarcode(any()))
                .thenAnswer((_) async => const Error(refused)),
        const CatalogEvent.barcodeSubmitted('7750182003013'),
      ),
      'an activation that fails': (
        () => when(
          () => repository.setProductActive(
            any(),
            isActive: any(named: 'isActive'),
          ),
        ).thenAnswer((_) async => const Error(refused)),
        const CatalogEvent.productActiveToggled('p-cusquena', false),
      ),
      'a cleared search': (() {}, const CatalogEvent.searchCleared()),
    };

    setUpAll(() => registerFallbackValue(StockExitType.shrinkage));

    setUp(() {
      saving = Completer();
      when(() => repository.recordStocktake(any(), any()))
          .thenAnswer((_) => saving.future);
      when(
        () => repository.recordStockExit(
          productId: any(named: 'productId'),
          type: any(named: 'type'),
          units: any(named: 'units'),
          reason: any(named: 'reason'),
          amount: any(named: 'amount'),
          userId: any(named: 'userId'),
        ),
      ).thenAnswer((_) => saving.future);
    });

    for (final MapEntry(key: save, value: submitted) in saves.entries) {
      for (final MapEntry(key: other, value: (arrange, happened))
          in others.entries) {
        test('not by $other while $save is recorded', () async {
          // Arrange
          arrange();
          final bloc = build();
          addTearDown(bloc.close);
          await open(bloc);
          var isAnswered = false;
          final answer = bloc.stream.settled(
            (state) => state.isSavingCount,
            orElse: () => bloc.state,
          )..whenComplete(() => isAnswered = true).ignore();
          bloc.add(submitted);
          await Future<void>.delayed(Duration.zero);
          final before = bloc.state;

          // Act
          bloc.add(happened);
          await Future<void>.delayed(Duration.zero);

          // Assert: it did end, and the dialog still waits.
          if (other != 'a cleared search') expect(bloc.state, isNot(before));
          expect(bloc.state.isSavingCount, isTrue);
          expect(isAnswered, isFalse);

          // Act
          saving.complete(const Error(refused));
          final state = await answer;

          // Assert
          expect(state?.countError, 'No se pudo.');
          expect(state?.isSavingCount, isFalse);
        });

        test('and $other after it does not drop the refusal of '
            '$save', () async {
          // Arrange
          arrange();
          final bloc = build();
          addTearDown(bloc.close);
          await open(bloc);
          saving.complete(const Error(refused));
          bloc.add(submitted);
          await Future<void>.delayed(Duration.zero);
          expect(bloc.state.countError, 'No se pudo.');

          // Act
          bloc.add(happened);
          await Future<void>.delayed(Duration.zero);

          // Assert
          expect(bloc.state.countError, 'No se pudo.');
        });
      }
    }

    test('and the catalog arriving again after a failure does not drop a '
        'refusal', () async {
      // Arrange
      final catalog = StreamController<List<ProductWithPackagings>>();
      addTearDown(catalog.close);
      when(() => repository.watchCatalog()).thenAnswer((_) => catalog.stream);
      others['a lookup that fails']!.$1();
      final bloc = build();
      addTearDown(bloc.close);
      await open(bloc);
      catalog.add([pilsen, cusquena]);
      await Future<void>.delayed(Duration.zero);
      bloc.add(const CatalogEvent.barcodeSubmitted('7750182003013'));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state, isA<CatalogFailure>());
      saving.complete(const Error(refused));
      bloc.add(saves['a stock exit']!);
      await Future<void>.delayed(Duration.zero);

      // Act
      catalog.add([cusquena]);
      await Future<void>.delayed(Duration.zero);

      // Assert
      expect(bloc.state, isA<CatalogReady>());
      expect(bloc.state.countError, 'No se pudo.');
    });
  });
}

StreamController<List<ProductWithPackagings>>? _controller;
