import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/quick_add_product_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/set_product_active_usecase.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/quick_add_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/catalog_fixtures.dart';
import '../../../../support/user_fixtures.dart';

class _MockCatalogRepository extends Mock implements CatalogRepository {}

class _MockQuickAddProductUseCase extends Mock
    implements QuickAddProductUseCase {}

void main() {
  late _MockCatalogRepository repository;
  late _MockQuickAddProductUseCase quickAddProduct;

  setUpAll(() {
    registerFallbackValue(
      const QuickAddProductParams(
        barcode: '',
        name: '',
        categoryId: '',
        price: 0,
        isChillable: false,
      ),
    );
  });

  setUp(() {
    repository = _MockCatalogRepository();
    quickAddProduct = _MockQuickAddProductUseCase();
    when(() => repository.watchCategories())
        .thenAnswer((_) => Stream.value([buildCategory()]));
  });

  QuickAddBloc build() => QuickAddBloc(
    repository,
    quickAddProduct,
    SetProductActiveUseCase(repository, signedInAdmin()),
  );

  group('opened', () {
    blocTest<QuickAddBloc, QuickAddState>(
      'should seed the form with the scanned barcode and load categories',
      build: build,
      act: (bloc) => bloc.add(
        const QuickAddEvent.opened(barcode: '7750182001019', chained: false),
      ),
      expect: () => [
        isA<QuickAddReady>()
            .having((s) => s.barcode, 'barcode', '7750182001019')
            .having((s) => s.categories, 'categories', isEmpty),
        isA<QuickAddReady>().having((s) => s.categories, 'categories', [
          buildCategory(),
        ]),
      ],
    );

    blocTest<QuickAddBloc, QuickAddState>(
      'should start with no barcode when opened from the "new product" '
      'button',
      build: build,
      act: (bloc) =>
          bloc.add(const QuickAddEvent.opened(barcode: null, chained: false)),
      expect: () => [
        isA<QuickAddReady>().having((s) => s.barcode, 'barcode', isNull),
        isA<QuickAddReady>(),
      ],
    );

    for (final chained in [false, true]) {
      blocTest<QuickAddBloc, QuickAddState>(
        'issue #72: should choose no category by itself '
        '(${chained ? 'bulk load' : 'quick add'})',
        build: build,
        act: (bloc) =>
            bloc.add(QuickAddEvent.opened(barcode: null, chained: chained)),
        skip: 1,
        expect: () => [
          isA<QuickAddReady>()
              .having((s) => s.categories, 'categories', [buildCategory()])
              .having((s) => s.categoryId, 'categoryId', isNull),
        ],
      );
    }
  });

  group('submitted', () {
    blocTest<QuickAddBloc, QuickAddState>(
      'should reject an empty name without calling the use case',
      build: build,
      seed: () => const QuickAddState.ready(
        chained: false,
        categories: [],
        barcode: '7750182001019',
        name: '',
        categoryId: 'cat-1',
        priceInput: '4.00',
        isChillable: false,
        surchargeInput: '',
      ),
      act: (bloc) => bloc.add(const QuickAddEvent.submitted()),
      expect: () => [
        isA<QuickAddReady>().having(
          (s) => s.errorMessage,
          'errorMessage',
          isNotNull,
        ),
      ],
      verify: (_) {
        verifyNever(() => quickAddProduct(any()));
      },
    );

    blocTest<QuickAddBloc, QuickAddState>(
      'should add to the session and bump saveToken, and reset the form when '
      'chained',
      build: build,
      seed: () => const QuickAddState.ready(
        chained: true,
        categories: [],
        barcode: '7750182001019',
        name: 'Gaseosa Inca Kola 500ml',
        categoryId: 'cat-1',
        priceInput: '3.50',
        isChillable: false,
        surchargeInput: '',
      ),
      setUp: () {
        when(() => quickAddProduct(any())).thenAnswer(
          (_) async =>
              Success(buildEntry(product: buildProduct(id: 'prod-new'))),
        );
      },
      act: (bloc) => bloc.add(const QuickAddEvent.submitted()),
      expect: () => [
        isA<QuickAddReady>().having((s) => s.isSaving, 'isSaving', isTrue),
        isA<QuickAddReady>()
            .having((s) => s.isSaving, 'isSaving', isFalse)
            .having((s) => s.sessionCount, 'sessionCount', 1)
            .having((s) => s.saveToken, 'saveToken', 1)
            // The side list shows it, newest first.
            .having(
              (s) => [for (final e in s.sessionAdded) e.product.id],
              'sessionAdded',
              ['prod-new'],
            )
            // Chained: reset to a blank entry for the next scan.
            .having((s) => s.name, 'name', '')
            .having((s) => s.barcode, 'barcode', isNull),
      ],
    );

    blocTest<QuickAddBloc, QuickAddState>(
      'should not reset the form when not chained, so the page can navigate '
      'away with the result still on screen',
      build: build,
      seed: () => const QuickAddState.ready(
        chained: false,
        categories: [],
        barcode: '7750182001019',
        name: 'Gaseosa Inca Kola 500ml',
        categoryId: 'cat-1',
        priceInput: '3.50',
        isChillable: false,
        surchargeInput: '',
      ),
      setUp: () {
        when(() => quickAddProduct(any())).thenAnswer(
          (_) async =>
              Success(buildEntry(product: buildProduct(id: 'prod-new'))),
        );
      },
      act: (bloc) => bloc.add(const QuickAddEvent.submitted()),
      expect: () => [
        isA<QuickAddReady>().having((s) => s.isSaving, 'isSaving', isTrue),
        isA<QuickAddReady>()
            .having((s) => s.saveToken, 'saveToken', 1)
            .having((s) => s.name, 'name', 'Gaseosa Inca Kola 500ml'),
      ],
    );

    blocTest<QuickAddBloc, QuickAddState>(
      'should keep the typed fields when the use case fails',
      build: build,
      seed: () => const QuickAddState.ready(
        chained: false,
        categories: [],
        barcode: '7750182001019',
        name: 'Ron Cartavio',
        categoryId: 'cat-1',
        priceInput: '25.00',
        isChillable: false,
        surchargeInput: '',
      ),
      setUp: () {
        when(() => quickAddProduct(any())).thenAnswer(
          (_) async => const Error(
            AppError.persistence(
              message: 'ya está registrado',
              code: '2067',
              context: 'saveProduct',
            ),
          ),
        );
      },
      act: (bloc) => bloc.add(const QuickAddEvent.submitted()),
      expect: () => [
        isA<QuickAddReady>().having((s) => s.isSaving, 'isSaving', isTrue),
        isA<QuickAddReady>()
            .having((s) => s.isSaving, 'isSaving', isFalse)
            .having((s) => s.errorMessage, 'errorMessage', 'ya está registrado')
            .having((s) => s.name, 'name', 'Ron Cartavio'),
      ],
    );
  });

  group('chillableToggled', () {
    blocTest<QuickAddBloc, QuickAddState>(
      'should clear the surcharge input when turned off — a hidden field '
      'must not resurrect a stale value',
      build: build,
      seed: () => const QuickAddState.ready(
        chained: false,
        categories: [],
        barcode: null,
        name: '',
        categoryId: 'cat-1',
        priceInput: '',
        isChillable: true,
        surchargeInput: '1.00',
      ),
      act: (bloc) => bloc.add(const QuickAddEvent.chillableToggled(false)),
      expect: () => [
        isA<QuickAddReady>()
            .having((s) => s.isChillable, 'isChillable', isFalse)
            .having((s) => s.surchargeInput, 'surchargeInput', ''),
      ],
    );
  });

  group('undoRequested', () {
    blocTest<QuickAddBloc, QuickAddState>(
      'should deactivate the last added product and decrement sessionCount',
      build: build,
      seed: () => QuickAddState.ready(
        chained: true,
        categories: const [],
        barcode: null,
        name: '',
        categoryId: 'cat-1',
        priceInput: '',
        isChillable: false,
        surchargeInput: '',
        lastAddedProductId: 'prod-new',
        lastAddedName: 'Gaseosa Inca Kola 500ml',
        sessionAdded: [
          buildEntry(product: buildProduct(id: 'prod-new')),
          buildEntry(product: buildProduct(id: 'prod-old')),
        ],
      ),
      setUp: () {
        when(() => repository.setProductActive('prod-new', isActive: false))
            .thenAnswer((_) async => const Success(null));
      },
      act: (bloc) => bloc.add(const QuickAddEvent.undoRequested()),
      expect: () => [
        isA<QuickAddReady>()
            .having((s) => s.sessionCount, 'sessionCount', 1)
            // The undone product leaves the side list; the rest stay.
            .having(
              (s) => [for (final e in s.sessionAdded) e.product.id],
              'sessionAdded',
              ['prod-old'],
            )
            .having((s) => s.lastAddedProductId, 'lastAddedProductId', isNull)
            .having((s) => s.undoToken, 'undoToken', 1),
      ],
    );

    // PR #3 review S3: undo and save each await the repository, and either
    // could land while the other is in flight.
    QuickAddReady sessionWithOne({bool isSaving = false}) =>
        QuickAddState.ready(
          chained: true,
          categories: const [],
          barcode: '7750182009999',
          name: 'Agua Cielo 625ml',
          categoryId: 'cat-1',
          priceInput: '1.50',
          isChillable: false,
          surchargeInput: '',
          isSaving: isSaving,
          lastAddedProductId: 'prod-old',
          lastAddedName: 'Gaseosa Inca Kola 500ml',
          sessionAdded: [buildEntry(product: buildProduct(id: 'prod-old'))],
        ) as QuickAddReady;

    blocTest<QuickAddBloc, QuickAddState>(
      'should refuse to undo while a save is in flight',
      build: build,
      seed: () => sessionWithOne(isSaving: true),
      act: (bloc) => bloc.add(const QuickAddEvent.undoRequested()),
      expect: () => <QuickAddState>[],
      verify: (_) => verifyNever(
        () => repository.setProductActive(
          any(),
          isActive: any(named: 'isActive'),
        ),
      ),
    );

    blocTest<QuickAddBloc, QuickAddState>(
      'should keep a product saved while the undo was in flight',
      build: build,
      seed: sessionWithOne,
      setUp: () {
        final undo = Completer<Result<void, AppError>>();
        when(() => repository.setProductActive('prod-old', isActive: false))
            .thenAnswer((_) {
              // The undo finishes only after the save below has landed.
              Future<void>.delayed(
                const Duration(milliseconds: 5),
                () => undo.complete(const Success(null)),
              );
              return undo.future;
            });
        when(() => quickAddProduct(any())).thenAnswer(
          (_) async =>
              Success(buildEntry(product: buildProduct(id: 'prod-newer'))),
        );
      },
      act: (bloc) async {
        bloc.add(const QuickAddEvent.undoRequested());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const QuickAddEvent.submitted());
      },
      wait: const Duration(milliseconds: 20),
      verify: (bloc) {
        final state = bloc.state as QuickAddReady;
        expect(
          [for (final e in state.sessionAdded) e.product.id],
          ['prod-newer'],
        );
        // The newer product is still the one undo would remove next.
        expect(state.lastAddedProductId, 'prod-newer');
        expect(state.sessionCount, 1);
      },
    );
  });
}
