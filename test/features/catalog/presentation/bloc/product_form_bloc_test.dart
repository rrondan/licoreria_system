import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/save_product_usecase.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/product_form_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/catalog_fixtures.dart';

class _MockCatalogRepository extends Mock implements CatalogRepository {}

class _MockSaveProductUseCase extends Mock implements SaveProductUseCase {}

void main() {
  late _MockCatalogRepository repository;
  late _MockSaveProductUseCase saveProduct;

  final entry = buildEntry(
    product: buildProduct(id: 'prod-1'),
    packagings: [
      buildPackaging(id: 'p1', factor: 1, isDefault: true),
      buildPackaging(id: 'p2', factor: 12, isDefault: false, barcode: null),
    ],
  );

  setUpAll(() {
    registerFallbackValue(
      SaveProductParams(
        product: buildProduct(),
        isNew: false,
        packagings: const [],
        returnableLinksByPackagingId: const {},
      ),
    );
  });

  setUp(() {
    repository = _MockCatalogRepository();
    saveProduct = _MockSaveProductUseCase();
    when(
      () => repository.watchCatalog(),
    ).thenAnswer((_) => Stream.value([entry]));
    when(
      () => repository.watchCategories(),
    ).thenAnswer((_) => Stream.value([buildCategory()]));
  });

  ProductFormBloc build() => ProductFormBloc(repository, saveProduct);

  group('opened', () {
    blocTest<ProductFormBloc, ProductFormState>(
      'should seed the draft from the matching product in the catalog stream',
      build: build,
      act: (bloc) => bloc.add(const ProductFormEvent.opened('prod-1')),
      expect: () => [
        isA<ProductFormReady>()
            .having((s) => s.product.id, 'product.id', 'prod-1')
            .having((s) => s.packagings, 'packagings', hasLength(2)),
        // The categories stream lands right after and patches the draft
        // in place, the same two-subscription pattern QuickAddBloc uses.
        isA<ProductFormReady>().having(
          (s) => s.categories,
          'categories',
          [buildCategory()],
        ),
      ],
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should stay loading if the catalog stream never contains this id',
      build: build,
      setUp: () {
        when(
          () => repository.watchCatalog(),
        ).thenAnswer((_) => Stream.value([buildEntry(product: buildProduct(id: 'other'))]));
      },
      act: (bloc) => bloc.add(const ProductFormEvent.opened('prod-1')),
      expect: () => <Object>[],
    );
  });

  group('field changes', () {
    blocTest<ProductFormBloc, ProductFormState>(
      'nameChanged should update only the name, keeping every other field',
      build: build,
      seed: () => ProductFormState.ready(
        product: entry.product,
        packagings: entry.packagings,
        returnableLinksByPackagingId: const {},
        returnableProducts: const [],
        categories: const [],
      ),
      act: (bloc) =>
          bloc.add(const ProductFormEvent.nameChanged('Nombre nuevo')),
      expect: () => [
        isA<ProductFormReady>()
            .having((s) => s.product.name, 'name', 'Nombre nuevo')
            .having(
              (s) => s.product.categoryId,
              'categoryId',
              entry.product.categoryId,
            ),
      ],
    );
  });

  group('packagingSaved', () {
    blocTest<ProductFormBloc, ProductFormState>(
      'should replace an existing packaging by id',
      build: build,
      seed: () => ProductFormState.ready(
        product: entry.product,
        packagings: entry.packagings,
        returnableLinksByPackagingId: const {},
        returnableProducts: const [],
        categories: const [],
      ),
      act: (bloc) => bloc.add(
        ProductFormEvent.packagingSaved(
          buildPackaging(id: 'p1', factor: 1, price: 999),
          const [],
        ),
      ),
      expect: () => [
        isA<ProductFormReady>().having(
          (s) => s.packagings.firstWhere((p) => p.id == 'p1').price,
          'p1.price',
          999,
        ),
      ],
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should append a packaging whose id is not in the draft yet',
      build: build,
      seed: () => ProductFormState.ready(
        product: entry.product,
        packagings: entry.packagings,
        returnableLinksByPackagingId: const {},
        returnableProducts: const [],
        categories: const [],
      ),
      act: (bloc) => bloc.add(
        ProductFormEvent.packagingSaved(
          buildPackaging(id: 'p3', factor: 6, isDefault: false, barcode: null),
          const [],
        ),
      ),
      expect: () => [
        isA<ProductFormReady>().having(
          (s) => s.packagings,
          'packagings',
          hasLength(3),
        ),
      ],
    );
  });

  group('packagingActiveToggled', () {
    blocTest<ProductFormBloc, ProductFormState>(
      'should call the repository immediately, not wait for submitted',
      build: build,
      seed: () => ProductFormState.ready(
        product: entry.product,
        packagings: entry.packagings,
        returnableLinksByPackagingId: const {},
        returnableProducts: const [],
        categories: const [],
      ),
      setUp: () {
        when(
          () => repository.setPackagingActive('p1', isActive: false),
        ).thenAnswer((_) async => const Success(null));
      },
      act: (bloc) => bloc.add(
        const ProductFormEvent.packagingActiveToggled('p1', false),
      ),
      verify: (_) {
        verify(
          () => repository.setPackagingActive('p1', isActive: false),
        ).called(1);
      },
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should not patch the draft locally on success — INV-01\'s promotion '
      'rule lives only in the datasource (2026-08-16 correction)',
      build: build,
      seed: () => ProductFormState.ready(
        product: entry.product,
        packagings: entry.packagings,
        returnableLinksByPackagingId: const {},
        returnableProducts: const [],
        categories: const [],
      ),
      setUp: () {
        when(
          () => repository.setPackagingActive('p1', isActive: false),
        ).thenAnswer((_) async => const Success(null));
      },
      act: (bloc) => bloc.add(
        const ProductFormEvent.packagingActiveToggled('p1', false),
      ),
      // No state at all: a successful toggle emits nothing of its own. An
      // earlier version emitted a locally re-derived promotion here, which
      // is exactly the duplication this test now guards against.
      expect: () => <Object>[],
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should adopt a promoted default from the next catalog emission — '
      'derived from the datasource\'s state, not re-derived locally',
      build: build,
      setUp: () {
        final promoted = buildEntry(
          product: entry.product,
          packagings: [
            entry.packagings[0].copyWith(isActive: false, isDefault: false),
            entry.packagings[1].copyWith(isDefault: true),
          ],
        );
        when(() => repository.watchCatalog()).thenAnswer(
          (_) => Stream.fromIterable([
            [entry],
            [promoted],
          ]),
        );
      },
      act: (bloc) => bloc.add(const ProductFormEvent.opened('prod-1')),
      wait: const Duration(milliseconds: 10),
      verify: (bloc) {
        final state = bloc.state as ProductFormReady;
        final p1 = state.packagings.firstWhere((p) => p.id == 'p1');
        final p2 = state.packagings.firstWhere((p) => p.id == 'p2');
        expect(p1.isActive, isFalse);
        expect(p1.isDefault, isFalse);
        expect(p2.isDefault, isTrue);
      },
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should surface the error and leave the draft unchanged on failure',
      build: build,
      seed: () => ProductFormState.ready(
        product: entry.product,
        packagings: entry.packagings,
        returnableLinksByPackagingId: const {},
        returnableProducts: const [],
        categories: const [],
      ),
      setUp: () {
        when(
          () => repository.setPackagingActive('p1', isActive: false),
        ).thenAnswer(
          (_) async => const Error(
            AppError.business(
              message: 'no se puede desactivar la única presentación activa',
              code: 'INV-02',
              context: 'setPackagingActive',
            ),
          ),
        );
      },
      act: (bloc) => bloc.add(
        const ProductFormEvent.packagingActiveToggled('p1', false),
      ),
      expect: () => [
        isA<ProductFormReady>()
            .having(
              (s) => s.errorMessage,
              'errorMessage',
              'no se puede desactivar la única presentación activa',
            )
            .having(
              (s) => s.packagings.firstWhere((p) => p.id == 'p1').isActive,
              'p1.isActive',
              isTrue,
            ),
      ],
    );
  });

  group('submitted', () {
    blocTest<ProductFormBloc, ProductFormState>(
      'should call SaveProductUseCase with isNew: false and bump saveToken '
      'on success',
      build: build,
      seed: () => ProductFormState.ready(
        product: entry.product,
        packagings: entry.packagings,
        returnableLinksByPackagingId: const {},
        returnableProducts: const [],
        categories: const [],
      ),
      setUp: () {
        when(
          () => saveProduct(any()),
        ).thenAnswer((_) async => Success(entry));
      },
      act: (bloc) => bloc.add(const ProductFormEvent.submitted()),
      expect: () => [
        isA<ProductFormReady>().having((s) => s.isSaving, 'isSaving', isTrue),
        isA<ProductFormReady>()
            .having((s) => s.isSaving, 'isSaving', isFalse)
            .having((s) => s.saveToken, 'saveToken', 1),
      ],
      verify: (_) {
        final captured =
            verify(() => saveProduct(captureAny())).captured.single
                as SaveProductParams;
        expect(captured.isNew, isFalse);
      },
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should keep the draft and show the message when the use case fails',
      build: build,
      seed: () => ProductFormState.ready(
        product: entry.product,
        packagings: entry.packagings,
        returnableLinksByPackagingId: const {},
        returnableProducts: const [],
        categories: const [],
      ),
      setUp: () {
        when(() => saveProduct(any())).thenAnswer(
          (_) async => const Error(
            AppError.validation(
              message: 'debe haber exactamente una presentación por defecto',
              code: 'INV-01',
              context: 'SaveProductUseCase',
            ),
          ),
        );
      },
      act: (bloc) => bloc.add(const ProductFormEvent.submitted()),
      expect: () => [
        isA<ProductFormReady>().having((s) => s.isSaving, 'isSaving', isTrue),
        isA<ProductFormReady>()
            .having((s) => s.isSaving, 'isSaving', isFalse)
            .having(
              (s) => s.errorMessage,
              'errorMessage',
              'debe haber exactamente una presentación por defecto',
            )
            .having((s) => s.saveToken, 'saveToken', 0),
      ],
    );
  });
}
