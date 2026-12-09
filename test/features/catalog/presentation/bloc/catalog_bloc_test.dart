import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/catalog_fixtures.dart';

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
    when(
      () => repository.watchCatalog(),
    ).thenAnswer((_) => Stream.value([pilsen, cusquena]));
  });

  CatalogBloc build() => CatalogBloc(repository);

  group('opened', () {
    blocTest<CatalogBloc, CatalogState>(
      'should move from loading to ready when the stream emits',
      build: build,
      act: (bloc) => bloc.add(const CatalogEvent.opened()),
      expect: () => [
        isA<CatalogReady>().having(
          (state) => state.products,
          'products',
          [pilsen, cusquena],
        ),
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
      'BR-04: should highlight the product the barcode identifies',
      build: () {
        when(
          () => repository.findByBarcode('7750182003013'),
        ).thenAnswer((_) async => Success(cusquena));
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
              (state) => state.highlightedProductId,
              'highlighted',
              'p-cusquena',
            )
            // The list is not filtered down to one row: she scanned a code, so
            // the catalog stays visible with that product marked rather than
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
        when(
          () => repository.findByBarcode(any()),
        ).thenAnswer((_) async => const Success(null));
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
            .having((state) => state.highlightedProductId, 'highlighted', isNull)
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
        when(
          () => repository.watchCatalog(),
        ).thenAnswer((_) => controller.stream);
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
            .having((state) => state.currentSearchTerm, 'searchTerm', 'cusquena')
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
    test('should cancel the subscription so the stream stops feeding it',
        () async {
      // Arrange
      final controller = StreamController<List<ProductWithPackagings>>();
      when(() => repository.watchCatalog()).thenAnswer((_) => controller.stream);
      final bloc = build()..add(const CatalogEvent.opened());
      await Future<void>.delayed(Duration.zero);

      // Act
      await bloc.close();

      // Assert
      // BLoCs are factories (ADR-0005 rule 3), so a screen is built and torn down
      // repeatedly. A subscription that outlived its BLoC would leak one per visit.
      expect(controller.hasListener, isFalse);
      await controller.close();
    });
  });
}

StreamController<List<ProductWithPackagings>>? _controller;
