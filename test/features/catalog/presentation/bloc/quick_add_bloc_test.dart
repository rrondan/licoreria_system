import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/quick_add_product_usecase.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/quick_add_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/catalog_fixtures.dart';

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
    when(
      () => repository.watchCategories(),
    ).thenAnswer((_) => Stream.value([buildCategory()]));
  });

  QuickAddBloc build() => QuickAddBloc(repository, quickAddProduct);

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
        isA<QuickAddReady>().having(
          (s) => s.categories,
          'categories',
          [buildCategory()],
        ),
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
      'should bump sessionCount and saveToken, and reset the form when '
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
          (_) async => Success(
            buildEntry(product: buildProduct(id: 'prod-new')),
          ),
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
          (_) async => Success(
            buildEntry(product: buildProduct(id: 'prod-new')),
          ),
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
      act: (bloc) =>
          bloc.add(const QuickAddEvent.chillableToggled(false)),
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
        sessionCount: 2,
        lastAddedProductId: 'prod-new',
        lastAddedName: 'Gaseosa Inca Kola 500ml',
        sessionAdded: [
          buildEntry(product: buildProduct(id: 'prod-new')),
          buildEntry(product: buildProduct(id: 'prod-old')),
        ],
      ),
      setUp: () {
        when(
          () => repository.setProductActive('prod-new', isActive: false),
        ).thenAnswer((_) async => const Success(null));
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
  });
}
