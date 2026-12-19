import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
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
      buildPackaging(
        id: 'p2',
        factor: 12,
        isDefault: false,
        barcode: '7750182001026',
      ),
    ],
  );

  // [entry] once quick add, finding p2 by its code, brought it back: the
  // repository stamps the row it reactivates.
  final reactivated = entry.copyWith(
    packagings: [
      entry.packagings[0],
      entry.packagings[1].copyWith(updatedAt: 50),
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
    when(() => repository.watchCatalog())
        .thenAnswer((_) => Stream.value([entry]));
    when(() => repository.watchCategories())
        .thenAnswer((_) => Stream.value([buildCategory()]));
    when(() => repository.findReturnableLinks(any()))
        .thenAnswer((_) async => const Success({}));
    when(() => repository.findPackagingsLinkingTo(any()))
        .thenAnswer((_) async => const Success([]));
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
        isA<ProductFormReady>().having((s) => s.categories, 'categories', [
          buildCategory(),
        ]),
      ],
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should stay loading if the catalog stream never contains this id',
      build: build,
      setUp: () {
        when(() => repository.watchCatalog()).thenAnswer(
          (_) => Stream.value([buildEntry(product: buildProduct(id: 'other'))]),
        );
      },
      act: (bloc) => bloc.add(const ProductFormEvent.opened('prod-1')),
      expect: () => <Object>[],
    );
  });

  group('stored returnable links — INV-08, PR #1 review', () {
    // The draft used to start with no links at all, so re-saving a packaging
    // — even just to change its price — replaced its stored links with
    // nothing. These pin the fix: the draft starts from what is stored.
    final crateLinks = {
      'p2': [
        buildReturnableLink(id: 'l1', packagingId: 'p2', quantity: 12),
        buildReturnableLink(
          id: 'l2',
          packagingId: 'p2',
          returnableProductId: 'prod-crate',
        ),
      ],
    };

    blocTest<ProductFormBloc, ProductFormState>(
      'should seed the draft with the links already stored',
      build: build,
      setUp: () {
        when(() => repository.findReturnableLinks('prod-1'))
            .thenAnswer((_) async => Success(crateLinks));
      },
      act: (bloc) => bloc.add(const ProductFormEvent.opened('prod-1')),
      skip: 1, // the categories patch is covered above
      expect: () => [
        isA<ProductFormReady>().having(
          (s) => s.returnableLinksByPackagingId,
          'returnableLinksByPackagingId',
          crateLinks,
        ),
      ],
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should save the stored links back when only the price was edited',
      build: build,
      setUp: () {
        when(() => repository.findReturnableLinks('prod-1'))
            .thenAnswer((_) async => Success(crateLinks));
        when(() => saveProduct(any())).thenAnswer((_) async => Success(entry));
      },
      act: (bloc) async {
        bloc.add(const ProductFormEvent.opened('prod-1'));
        final ready = await bloc.stream.firstWhere(
          (s) => s is ProductFormReady,
        ) as ProductFormReady;
        // What the page does: open the dialog on the crate with the links
        // the draft holds for it, and get them back untouched — she only
        // changed the price. Before the fix the draft held none, so this
        // handed back an empty list and the save deleted the real links.
        final crate = entry.packagings.firstWhere((p) => p.id == 'p2');
        final linksGivenToDialog =
            ready.returnableLinksByPackagingId['p2'] ?? const [];
        bloc
          ..add(
            ProductFormEvent.packagingSaved(
              crate.copyWith(price: 4800),
              linksGivenToDialog,
            ),
          )
          ..add(const ProductFormEvent.submitted());
      },
      verify: (_) {
        final captured =
            verify(() => saveProduct(captureAny())).captured.single
                as SaveProductParams;
        expect(captured.returnableLinksByPackagingId['p2'], crateLinks['p2']);
      },
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should refuse to open, not open empty, when the links cannot be read',
      build: build,
      setUp: () {
        when(() => repository.findReturnableLinks('prod-1')).thenAnswer(
          (_) async => const Error(
            AppError.persistence(
              message: 'La base de datos está ocupada.',
              code: '5',
              context: 'findReturnableLinks',
            ),
          ),
        );
      },
      act: (bloc) => bloc.add(const ProductFormEvent.opened('prod-1')),
      expect: () => [
        const ProductFormState.failure(
          message: 'La base de datos está ocupada.',
        ),
      ],
      verify: (_) {
        // No draft means nothing to save: the catalog is never even watched.
        verifyNever(() => repository.watchCatalog());
      },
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

  group('packagingSaved — the active flag is drafted, D45.3 and D46.2', () {
    late StreamController<List<ProductWithPackagings>> catalog;

    // p2 starts inactive, so the dialog can bring it back.
    final stored = buildEntry(
      product: entry.product,
      packagings: [
        entry.packagings[0],
        entry.packagings[1].copyWith(isActive: false),
      ],
    );

    // Both active, and the crate is the default.
    final crateDefault = buildEntry(
      product: entry.product,
      packagings: [
        entry.packagings[0].copyWith(isDefault: false),
        entry.packagings[1].copyWith(isDefault: true),
      ],
    );

    setUp(() {
      catalog = StreamController<List<ProductWithPackagings>>();
      when(() => repository.watchCatalog()).thenAnswer((_) => catalog.stream);
    });

    tearDown(() => catalog.close());

    Future<void> open(
      ProductFormBloc bloc, [
      ProductWithPackagings? opening,
    ]) async {
      bloc.add(const ProductFormEvent.opened('prod-1'));
      await Future<void>.delayed(Duration.zero);
      catalog.add([opening ?? stored]);
      await Future<void>.delayed(Duration.zero);
    }

    Packaging p(ProductFormBloc bloc, String id) =>
        (bloc.state as ProductFormReady).packagings.firstWhere(
          (packaging) => packaging.id == id,
        );

    void verifyNothingWritten() {
      verifyNever(
        () => repository.setPackagingActive(
          any(),
          isActive: any(named: 'isActive'),
        ),
      );
      verifyNever(() => saveProduct(any()));
    }

    blocTest<ProductFormBloc, ProductFormState>(
      'D45.3: should draft a stored packaging\'s new flag with the rest, and '
      'write nothing',
      build: build,
      act: (bloc) async {
        await open(bloc);
        bloc.add(
          ProductFormEvent.packagingSaved(
            stored.packagings[1].copyWith(isActive: true, price: 999),
            const [],
          ),
        );
        await Future<void>.delayed(Duration.zero);
      },
      verify: (bloc) {
        verifyNothingWritten();
        expect(p(bloc, 'p2').price, 999);
        expect(p(bloc, 'p2').isActive, isTrue);
      },
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'D45.3: should keep an unsaved flag through a catalog emission',
      build: build,
      act: (bloc) async {
        await open(bloc);
        bloc.add(
          ProductFormEvent.packagingSaved(
            stored.packagings[1].copyWith(isActive: true),
            const [],
          ),
        );
        await Future<void>.delayed(Duration.zero);
        // Something else was written: the stored p2 is still inactive.
        catalog.add([stored]);
        await Future<void>.delayed(Duration.zero);
      },
      verify: (bloc) => expect(p(bloc, 'p2').isActive, isTrue),
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should save back a packaging that quick add reactivated while the form '
      'was open',
      build: build,
      setUp: () {
        when(() => saveProduct(any())).thenAnswer((_) async => Success(entry));
      },
      act: (bloc) async {
        await open(bloc);
        // The sale scans p2's code twice: quick add brings it back, and the
        // form is still open in the Catálogo tab.
        catalog.add([reactivated]);
        await Future<void>.delayed(Duration.zero);
        bloc
          ..add(const ProductFormEvent.nameChanged('Otro nombre'))
          ..add(const ProductFormEvent.submitted());
        for (var i = 0; i < 5; i++) {
          await Future<void>.delayed(Duration.zero);
        }
      },
      verify: (bloc) {
        final params =
            verify(() => saveProduct(captureAny())).captured.single
                as SaveProductParams;
        expect(params.packagings, reactivated.packagings);
      },
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should keep the price she typed, and the flag quick add changed, on '
      'the same packaging',
      build: build,
      act: (bloc) async {
        await open(bloc);
        bloc.add(
          ProductFormEvent.packagingSaved(
            stored.packagings[1].copyWith(price: 999, updatedAt: 5),
            const [],
          ),
        );
        await Future<void>.delayed(Duration.zero);
        catalog.add([reactivated]);
        await Future<void>.delayed(Duration.zero);
      },
      verify: (bloc) {
        expect(p(bloc, 'p2').price, 999);
        expect(p(bloc, 'p2').isActive, isTrue);
        expect(bloc.state.hasUnsavedChanges, isTrue);
      },
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'D46.2, INV-01: setting the default aside should hand it to the active '
      'packaging of smallest factor, in the draft',
      build: build,
      act: (bloc) async {
        await open(bloc, crateDefault);
        // The dialog un-ticks the default when its switch goes off.
        bloc.add(
          ProductFormEvent.packagingSaved(
            crateDefault.packagings[1].copyWith(
              isActive: false,
              isDefault: false,
            ),
            const [],
          ),
        );
        await Future<void>.delayed(Duration.zero);
      },
      verify: (bloc) {
        verifyNothingWritten();
        expect(p(bloc, 'p2').isActive, isFalse);
        expect(p(bloc, 'p2').isDefault, isFalse);
        expect(p(bloc, 'p1').isDefault, isTrue);
      },
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'D46.2, INV-01: should save the default it handed on, one active '
      'default in all',
      build: build,
      setUp: () {
        when(() => saveProduct(any())).thenAnswer((_) async => Success(entry));
      },
      act: (bloc) async {
        await open(bloc, crateDefault);
        bloc
          ..add(
            ProductFormEvent.packagingSaved(
              crateDefault.packagings[1].copyWith(
                isActive: false,
                isDefault: false,
              ),
              const [],
            ),
          )
          ..add(const ProductFormEvent.submitted());
        // The save reads the linking packagings first, then saves.
        for (var i = 0; i < 5; i++) {
          await Future<void>.delayed(Duration.zero);
        }
      },
      verify: (_) {
        final params =
            verify(() => saveProduct(captureAny())).captured.single
                as SaveProductParams;
        final defaults = [
          for (final packaging in params.packagings)
            if (packaging.isActive && packaging.isDefault) packaging.id,
        ];
        expect(defaults, ['p1']);
      },
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should hand nothing on when the packaging set aside was not the '
      'default',
      build: build,
      act: (bloc) async {
        await open(bloc, entry);
        bloc.add(
          ProductFormEvent.packagingSaved(
            entry.packagings[1].copyWith(isActive: false),
            const [],
          ),
        );
        await Future<void>.delayed(Duration.zero);
      },
      verify: (bloc) {
        expect(p(bloc, 'p1').isDefault, isTrue);
        expect(p(bloc, 'p2').isDefault, isFalse);
      },
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should keep the default she picked in the same dialog that '
      'reactivates the packaging',
      build: build,
      act: (bloc) async {
        await open(bloc);
        bloc.add(
          ProductFormEvent.packagingSaved(
            stored.packagings[1].copyWith(isActive: true, isDefault: true),
            const [],
          ),
        );
        await Future<void>.delayed(Duration.zero);
        catalog.add([stored]);
        await Future<void>.delayed(Duration.zero);
      },
      verify: (bloc) {
        expect(p(bloc, 'p2').isActive, isTrue);
        expect(p(bloc, 'p2').isDefault, isTrue);
        expect(p(bloc, 'p1').isDefault, isFalse);
      },
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should keep her default through a catalog emission that moved nothing',
      build: build,
      act: (bloc) async {
        await open(bloc);
        bloc.add(
          ProductFormEvent.packagingSaved(
            buildPackaging(id: 'p3', factor: 6, barcode: null),
            const [],
          ),
        );
        await Future<void>.delayed(Duration.zero);
        catalog.add([stored]);
        await Future<void>.delayed(Duration.zero);
      },
      verify: (bloc) {
        // A radio: picking p3 un-picked p1, and the re-emission kept it so.
        expect(p(bloc, 'p3').isDefault, isTrue);
        expect(p(bloc, 'p1').isDefault, isFalse);
      },
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should draft the flag of a packaging the database does not have',
      build: build,
      act: (bloc) async {
        await open(bloc);
        final draftOnly = buildPackaging(
          id: 'p3',
          factor: 6,
          isDefault: false,
          barcode: null,
        );
        bloc
          ..add(ProductFormEvent.packagingSaved(draftOnly, const []))
          ..add(
            ProductFormEvent.packagingSaved(
              draftOnly.copyWith(isActive: false),
              const [],
            ),
          );
        await Future<void>.delayed(Duration.zero);
      },
      verify: (bloc) {
        verifyNothingWritten();
        expect(p(bloc, 'p3').isActive, isFalse);
      },
    );
  });

  group('hasUnsavedChanges — D45.3', () {
    late StreamController<List<ProductWithPackagings>> catalog;

    setUp(() {
      catalog = StreamController<List<ProductWithPackagings>>();
      when(() => repository.watchCatalog()).thenAnswer((_) => catalog.stream);
      when(() => saveProduct(any())).thenAnswer((_) async => Success(entry));
    });

    tearDown(() => catalog.close());

    Future<void> open(ProductFormBloc bloc) async {
      bloc.add(const ProductFormEvent.opened('prod-1'));
      await Future<void>.delayed(Duration.zero);
      catalog.add([entry]);
      await Future<void>.delayed(Duration.zero);
    }

    Future<bool> after(
      ProductFormBloc bloc,
      List<ProductFormEvent> events,
    ) async {
      await open(bloc);
      events.forEach(bloc.add);
      for (var i = 0; i < 5; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      return bloc.state.hasUnsavedChanges;
    }

    test('should be false as the form opens', () async {
      final bloc = build();
      addTearDown(bloc.close);
      expect(await after(bloc, const []), isFalse);
    });

    test('should be true once a field of the product changes', () async {
      final bloc = build();
      addTearDown(bloc.close);
      expect(
        await after(bloc, const [ProductFormEvent.nameChanged('Otro nombre')]),
        isTrue,
      );
    });

    test(
      'should be true once a stored packaging\'s flag is switched',
      () async {
        final bloc = build();
        addTearDown(bloc.close);
        expect(
          await after(bloc, [
            ProductFormEvent.packagingSaved(
              entry.packagings[1].copyWith(isActive: false),
              const [],
            ),
          ]),
          isTrue,
        );
      },
    );

    test('should be false for a packaging the dialog gave back unchanged, '
        'stamped and with an empty list of links', () async {
      final bloc = build();
      addTearDown(bloc.close);
      expect(
        await after(bloc, [
          ProductFormEvent.packagingSaved(
            entry.packagings[1].copyWith(updatedAt: 999),
            const [],
          ),
        ]),
        isFalse,
      );
    });

    test('should be false when only the store changed: quick add reactivated '
        'a packaging and a sale moved the stock', () async {
      final bloc = build();
      addTearDown(bloc.close);
      bloc.add(const ProductFormEvent.opened('prod-1'));
      await Future<void>.delayed(Duration.zero);
      catalog.add([
        entry.copyWith(
          packagings: [
            entry.packagings[0],
            entry.packagings[1].copyWith(isActive: false),
          ],
        ),
      ]);
      await Future<void>.delayed(Duration.zero);
      catalog.add([
        reactivated.copyWith(
          product: entry.product.copyWith(
            currentStock: entry.product.currentStock - 1,
          ),
        ),
      ]);
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.hasUnsavedChanges, isFalse);
    });

    test('should be false after saving a new packaging that the stream then '
        'lists in another place', () async {
      final bloc = build();
      addTearDown(bloc.close);
      final sixPack = buildPackaging(
        id: 'p3',
        factor: 6,
        isDefault: false,
        barcode: null,
      );
      await after(bloc, [
        ProductFormEvent.packagingSaved(sixPack, const []),
        const ProductFormEvent.submitted(),
      ]);
      // Drafted last, listed by factor.
      catalog.add([
        entry.copyWith(
          packagings: [entry.packagings[0], sixPack, entry.packagings[1]],
        ),
      ]);
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.hasUnsavedChanges, isFalse);
    });

    test('should be false again after a save', () async {
      final bloc = build();
      addTearDown(bloc.close);
      expect(
        await after(bloc, const [
          ProductFormEvent.nameChanged('Otro nombre'),
          ProductFormEvent.submitted(),
        ]),
        isFalse,
      );
    });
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
        when(() => saveProduct(any())).thenAnswer((_) async => Success(entry));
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

  group('un-flagging a linked envase — D6.1, decided 2026-12-09', () {
    // A crate that is no longer returnable cannot stay linked (INV-08). The
    // save removes the links, so she sees which packagings lose the deposit
    // and confirms before anything is written.
    final crate = buildProduct(id: 'prod-crate', isReturnable: true);
    final linking = [
      buildEntry(
        product: buildProduct(id: 'prod-beer', name: 'Cerveza Pilsen 620 ml'),
        packagings: [buildPackaging(id: 'p-jaba', factor: 12, name: 'Jaba')],
      ),
    ];

    late Completer<Result<List<ProductWithPackagings>, AppError>> lookup;

    ProductFormState readyWith({required bool isReturnable}) =>
        ProductFormState.ready(
          product: crate.copyWith(isReturnable: isReturnable),
          packagings: entry.packagings,
          returnableLinksByPackagingId: const {},
          returnableProducts: const [],
          categories: const [],
        );

    blocTest<ProductFormBloc, ProductFormState>(
      'should ask first, saving nothing, when other packagings link it',
      build: build,
      seed: () => readyWith(isReturnable: false),
      setUp: () {
        when(() => repository.findPackagingsLinkingTo('prod-crate'))
            .thenAnswer((_) async => Success(linking));
      },
      act: (bloc) => bloc.add(const ProductFormEvent.submitted()),
      expect: () => [
        isA<ProductFormReady>().having((s) => s.isSaving, 'isSaving', isTrue),
        isA<ProductFormReady>()
            .having((s) => s.isSaving, 'isSaving', isFalse)
            .having((s) => s.packagingsToUnlink, 'packagingsToUnlink', linking)
            .having((s) => s.saveToken, 'saveToken', 0),
      ],
      verify: (_) => verifyNever(() => saveProduct(any())),
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should save un-flagged once she confirms',
      build: build,
      seed: () => readyWith(isReturnable: false),
      setUp: () {
        when(() => repository.findPackagingsLinkingTo('prod-crate'))
            .thenAnswer((_) async => Success(linking));
        when(() => saveProduct(any())).thenAnswer((_) async => Success(entry));
      },
      act: (bloc) async {
        bloc.add(const ProductFormEvent.submitted());
        await bloc.stream.firstWhere(
          (s) => s is ProductFormReady && s.packagingsToUnlink != null,
        );
        bloc.add(const ProductFormEvent.unlinkConfirmed());
      },
      skip: 2, // the confirmation request, pinned above
      expect: () => [
        isA<ProductFormReady>()
            .having((s) => s.isSaving, 'isSaving', isTrue)
            .having((s) => s.packagingsToUnlink, 'packagingsToUnlink', isNull),
        isA<ProductFormReady>()
            .having((s) => s.isSaving, 'isSaving', isFalse)
            .having((s) => s.saveToken, 'saveToken', 1),
      ],
      verify: (_) {
        final captured =
            verify(() => saveProduct(captureAny())).captured.single
                as SaveProductParams;
        expect(captured.product.isReturnable, isFalse);
      },
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should mark it returnable again and save nothing when she backs out',
      build: build,
      seed: () => readyWith(isReturnable: false),
      setUp: () {
        when(() => repository.findPackagingsLinkingTo('prod-crate'))
            .thenAnswer((_) async => Success(linking));
      },
      act: (bloc) async {
        bloc.add(const ProductFormEvent.submitted());
        await bloc.stream.firstWhere(
          (s) => s is ProductFormReady && s.packagingsToUnlink != null,
        );
        bloc.add(const ProductFormEvent.unlinkDeclined());
      },
      skip: 2,
      expect: () => [
        isA<ProductFormReady>()
            .having((s) => s.product.isReturnable, 'isReturnable', isTrue)
            .having((s) => s.packagingsToUnlink, 'packagingsToUnlink', isNull)
            .having((s) => s.saveToken, 'saveToken', 0),
      ],
      verify: (_) => verifyNever(() => saveProduct(any())),
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should save directly when nothing links it',
      build: build,
      seed: () => readyWith(isReturnable: false),
      setUp: () {
        when(() => saveProduct(any())).thenAnswer((_) async => Success(entry));
      },
      act: (bloc) => bloc.add(const ProductFormEvent.submitted()),
      expect: () => [
        isA<ProductFormReady>().having((s) => s.isSaving, 'isSaving', isTrue),
        // The save's own isSaving emission equals the one above, so bloc
        // dedupes it; what matters is that the save ran.
        isA<ProductFormReady>()
            .having((s) => s.packagingsToUnlink, 'packagingsToUnlink', isNull)
            .having((s) => s.saveToken, 'saveToken', 1),
      ],
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should not even ask while the product stays returnable',
      build: build,
      seed: () => readyWith(isReturnable: true),
      setUp: () {
        when(() => saveProduct(any())).thenAnswer((_) async => Success(entry));
      },
      act: (bloc) => bloc.add(const ProductFormEvent.submitted()),
      verify: (_) {
        verifyNever(() => repository.findPackagingsLinkingTo(any()));
        verify(() => saveProduct(any())).called(1);
      },
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should keep an edit that lands while it looks for linking packagings',
      build: build,
      seed: () => readyWith(isReturnable: false),
      setUp: () {
        lookup = Completer<Result<List<ProductWithPackagings>, AppError>>();
        when(() => repository.findPackagingsLinkingTo('prod-crate'))
            .thenAnswer((_) => lookup.future);
      },
      act: (bloc) async {
        bloc.add(const ProductFormEvent.submitted());
        await bloc.stream.firstWhere(
          (s) => s is ProductFormReady && s.isSaving,
        );
        bloc.add(const ProductFormEvent.nameChanged('Jaba nueva'));
        await bloc.stream.firstWhere(
          (s) => s is ProductFormReady && s.product.name == 'Jaba nueva',
        );
        lookup.complete(Success(linking));
      },
      skip: 2, // saving, then the edit
      expect: () => [
        isA<ProductFormReady>()
            .having((s) => s.product.name, 'name', 'Jaba nueva')
            .having((s) => s.packagingsToUnlink, 'packagingsToUnlink', linking),
      ],
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should show the message and save nothing when the check fails',
      build: build,
      seed: () => readyWith(isReturnable: false),
      setUp: () {
        when(() => repository.findPackagingsLinkingTo('prod-crate')).thenAnswer(
          (_) async => const Error(
            AppError.persistence(
              message: 'La base de datos está ocupada.',
              code: '5',
              context: 'findPackagingsLinkingTo',
            ),
          ),
        );
      },
      act: (bloc) => bloc.add(const ProductFormEvent.submitted()),
      skip: 1,
      expect: () => [
        isA<ProductFormReady>()
            .having((s) => s.isSaving, 'isSaving', isFalse)
            .having(
              (s) => s.errorMessage,
              'errorMessage',
              'La base de datos está ocupada.',
            )
            .having((s) => s.packagingsToUnlink, 'packagingsToUnlink', isNull),
      ],
      verify: (_) => verifyNever(() => saveProduct(any())),
    );
  });

  group('retryRequested — PR #1 follow-up review', () {
    blocTest<ProductFormBloc, ProductFormState>(
      'should open the form once the links can be read again',
      build: build,
      setUp: () {
        var calls = 0;
        when(() => repository.findReturnableLinks('prod-1'))
            .thenAnswer((_) async {
              calls++;
              return calls == 1
                  ? const Error(
                      AppError.persistence(
                        message: 'La base de datos está ocupada.',
                        code: '5',
                        context: 'findReturnableLinks',
                      ),
                    )
                  : const Success({});
            });
      },
      act: (bloc) async {
        bloc.add(const ProductFormEvent.opened('prod-1'));
        await bloc.stream.firstWhere((s) => s is ProductFormFailure);
        bloc.add(const ProductFormEvent.retryRequested());
      },
      skip: 1, // the failure, pinned in the stored-links group
      expect: () => [
        const ProductFormState.loading(),
        isA<ProductFormReady>().having(
          (s) => s.product.id,
          'product.id',
          'prod-1',
        ),
        isA<ProductFormReady>(), // the categories patch
      ],
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should fail again, never fall back to an empty draft, if it still '
      'cannot read them',
      build: build,
      setUp: () {
        when(() => repository.findReturnableLinks('prod-1')).thenAnswer(
          (_) async => const Error(
            AppError.persistence(
              message: 'La base de datos está ocupada.',
              code: '5',
              context: 'findReturnableLinks',
            ),
          ),
        );
      },
      act: (bloc) async {
        bloc.add(const ProductFormEvent.opened('prod-1'));
        await bloc.stream.firstWhere((s) => s is ProductFormFailure);
        bloc.add(const ProductFormEvent.retryRequested());
      },
      expect: () => [
        const ProductFormState.failure(
          message: 'La base de datos está ocupada.',
        ),
        const ProductFormState.loading(),
        const ProductFormState.failure(
          message: 'La base de datos está ocupada.',
        ),
      ],
      verify: (_) => verifyNever(() => repository.watchCatalog()),
    );

    blocTest<ProductFormBloc, ProductFormState>(
      'should do nothing outside the failure state',
      build: build,
      seed: () => ProductFormState.ready(
        product: entry.product,
        packagings: entry.packagings,
        returnableLinksByPackagingId: const {},
        returnableProducts: const [],
        categories: const [],
      ),
      act: (bloc) => bloc.add(const ProductFormEvent.retryRequested()),
      expect: () => <Object>[],
      verify: (_) => verifyNever(() => repository.findReturnableLinks(any())),
    );
  });
}
