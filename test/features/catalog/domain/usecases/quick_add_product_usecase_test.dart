import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/quick_add_product_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/save_product_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/catalog_fixtures.dart';
import '../../../../support/user_fixtures.dart';

class _MockCatalogRepository extends Mock implements CatalogRepository {}

/// BR-93 — quick add assembles a **complete** product from the handful of
/// fields the form asks for, defaulting the rest, and is the only creation
/// path in the system (2026-08-16 decision).
void main() {
  late _MockCatalogRepository repository;
  late CurrentUser currentUser;
  late QuickAddProductUseCase useCase;

  setUpAll(() {
    registerFallbackValue(buildProduct());
    registerFallbackValue(<Packaging>[]);
    registerFallbackValue(<String, List<Object>>{});
  });

  setUp(() {
    repository = _MockCatalogRepository();
    currentUser = signedInAdmin();
    useCase = QuickAddProductUseCase(
      repository,
      SaveProductUseCase(repository, currentUser),
      currentUser,
    );
    // No existing match by default — every test below exercises the
    // create-new path unless it stubs findByBarcode itself.
    when(() => repository.findByBarcode(any()))
        .thenAnswer((_) async => const Success(null));
    when(
      () => repository.saveProduct(
        product: any(named: 'product'),
        isNew: any(named: 'isNew'),
        packagings: any(named: 'packagings'),
        returnableLinksByPackagingId: any(
          named: 'returnableLinksByPackagingId',
        ),
      ),
    ).thenAnswer((invocation) async {
      final product = invocation.namedArguments[#product] as Product;
      final packagings = (invocation.namedArguments[#packagings] as List)
          .cast<Packaging>();
      return Success(buildEntry(product: product, packagings: packagings));
    });
  });

  test('should build a product defaulted to zero stock, not returnable, '
      'no reorder level', () async {
    // Act
    await useCase(
      const QuickAddProductParams(
        barcode: '7750182001019',
        name: 'Gaseosa Inca Kola 500ml',
        categoryId: 'cat-1',
        price: 350,
        isChillable: false,
      ),
    );

    // Assert
    final captured =
        verify(
              () => repository.saveProduct(
                product: captureAny(named: 'product'),
                isNew: true,
                packagings: any(named: 'packagings'),
                returnableLinksByPackagingId: {},
              ),
            ).captured.single
            as Product;
    expect(captured.name, 'Gaseosa Inca Kola 500ml');
    expect(captured.categoryId, 'cat-1');
    expect(captured.currentStock, 0);
    expect(captured.reorderLevel, 0);
    expect(captured.isReturnable, isFalse);
    expect(captured.isChillable, isFalse);
    expect(captured.isActive, isTrue);
  });

  test('INV-02: creating a product generates its factor-1 packaging', () async {
    // Act
    await useCase(
      const QuickAddProductParams(
        barcode: '7750182001019',
        name: 'Gaseosa Inca Kola 500ml',
        categoryId: 'cat-1',
        price: 350,
        isChillable: true,
        chilledSurcharge: 50,
      ),
    );

    // Assert
    final captured =
        (verify(
                  () => repository.saveProduct(
                    product: any(named: 'product'),
                    isNew: true,
                    packagings: captureAny(named: 'packagings'),
                    returnableLinksByPackagingId: {},
                  ),
                ).captured.single
                as List)
            .cast<Packaging>();
    expect(captured, hasLength(1));
    final packaging = captured.single;
    expect(packaging.factor, 1);
    expect(packaging.isDefault, isTrue);
    expect(packaging.type, PackagingType.both);
    expect(packaging.barcode, '7750182001019');
    expect(packaging.price, 350);
    expect(packaging.chilledSurcharge, 50);
  });

  test(
    'should not carry a surcharge when the product is not chillable',
    () async {
      // Act — a surcharge typed before unchecking "chillable" must not survive.
      await useCase(
        const QuickAddProductParams(
          barcode: '7750182001019',
          name: 'Ron Cartavio',
          categoryId: 'cat-1',
          price: 2500,
          isChillable: false,
          chilledSurcharge: 50,
        ),
      );

      // Assert
      final captured =
          (verify(
                    () => repository.saveProduct(
                      product: any(named: 'product'),
                      isNew: true,
                      packagings: captureAny(named: 'packagings'),
                      returnableLinksByPackagingId: {},
                    ),
                  ).captured.single
                  as List)
              .cast<Packaging>();
      expect(captured.single.chilledSurcharge, isNull);
    },
  );

  group('INV-04: no barcode is NULL, never an empty string', () {
    // The unique index exempts only NULL. Before the PR #1 review fix, a
    // barcode-less product was stored with '' — so the second one created
    // from "Nuevo producto" hit the UNIQUE constraint.
    for (final typed in ['', '   ']) {
      test(
        'should store a null barcode when the field held "$typed"',
        () async {
          // Act
          await useCase(
            QuickAddProductParams(
              barcode: typed,
              name: 'Pisco Quebranta 700ml',
              categoryId: 'cat-1',
              price: 3500,
              isChillable: false,
            ),
          );

          // Assert
          final packagings =
              verify(
                    () => repository.saveProduct(
                      product: any(named: 'product'),
                      isNew: true,
                      packagings: captureAny(named: 'packagings'),
                      returnableLinksByPackagingId: {},
                    ),
                  ).captured.single
                  as List<Object?>;
          expect((packagings.single! as Packaging).barcode, isNull);
          // Nothing to look up either: an empty code cannot belong to anyone.
          verifyNever(() => repository.findByBarcode(any()));
        },
      );
    }

    test('should store the trimmed code when there is one', () async {
      // Act
      await useCase(
        const QuickAddProductParams(
          barcode: ' 7750182001019 ',
          name: 'Gaseosa Inca Kola 500ml',
          categoryId: 'cat-1',
          price: 350,
          isChillable: false,
        ),
      );

      // Assert
      final packagings =
          verify(
                () => repository.saveProduct(
                  product: any(named: 'product'),
                  isNew: true,
                  packagings: captureAny(named: 'packagings'),
                  returnableLinksByPackagingId: {},
                ),
              ).captured.single
              as List<Object?>;
      expect((packagings.single! as Packaging).barcode, '7750182001019');
    });
  });

  test('should re-propagate a repository failure', () async {
    // Arrange
    final repository = _MockCatalogRepository();
    final failingUseCase = QuickAddProductUseCase(
      repository,
      SaveProductUseCase(repository, currentUser),
      currentUser,
    );
    when(() => repository.findByBarcode(any()))
        .thenAnswer((_) async => const Success(null));
    const error = AppError.persistence(
      message: 'ya está registrado',
      code: '2067',
      context: 'saveProduct',
    );
    when(
      () => repository.saveProduct(
        product: any(named: 'product'),
        isNew: any(named: 'isNew'),
        packagings: any(named: 'packagings'),
        returnableLinksByPackagingId: any(
          named: 'returnableLinksByPackagingId',
        ),
      ),
    ).thenAnswer((_) async => const Error(error));

    // Act
    final result = await failingUseCase(
      const QuickAddProductParams(
        barcode: '7750182001019',
        name: 'Duplicado',
        categoryId: 'cat-1',
        price: 400,
        isChillable: false,
      ),
    );

    // Assert
    expect(result.errorOrNull, same(error));
  });

  group('when the barcode already belongs to a product — undo-then-rescan', () {
    test(
      'should re-propagate a lookup failure without attempting to create',
      () async {
        // Arrange
        const error = AppError.persistence(
          message: 'no se pudo leer',
          code: null,
          context: 'findByBarcode',
        );
        when(() => repository.findByBarcode(any()))
            .thenAnswer((_) async => const Error(error));

        // Act
        final result = await useCase(
          const QuickAddProductParams(
            barcode: '7750182001019',
            name: 'Gaseosa Inca Kola 500ml',
            categoryId: 'cat-1',
            price: 350,
            isChillable: false,
          ),
        );

        // Assert
        expect(result.errorOrNull, same(error));
        verifyNever(
          () => repository.saveProduct(
            product: any(named: 'product'),
            isNew: any(named: 'isNew'),
            packagings: any(named: 'packagings'),
            returnableLinksByPackagingId: any(
              named: 'returnableLinksByPackagingId',
            ),
          ),
        );
      },
    );

    test('should reactivate a deactivated product instead of creating a '
        'duplicate — this is what undo followed by rescanning needs', () async {
      // Arrange — INV-04's index only excludes deleted_at, not is_active, so
      // the deactivated product's packaging still owns this barcode.
      final deactivated = buildEntry(
        product: buildProduct(id: 'prod-undone', isActive: false),
        packagings: [
          buildPackaging(
            id: 'pack-undone',
            productId: 'prod-undone',
            barcode: '7750182001019',
          ),
        ],
      );
      when(() => repository.findByBarcode('7750182001019'))
          .thenAnswer((_) async => Success(deactivated));
      when(() => repository.setProductActive('prod-undone', isActive: true))
          .thenAnswer((_) async => const Success(null));

      // Act
      final result = await useCase(
        const QuickAddProductParams(
          barcode: '7750182001019',
          name: 'Gaseosa Inca Kola 500ml',
          categoryId: 'cat-1',
          price: 350,
          isChillable: false,
        ),
      );

      // Assert
      expect(result, isA<Success<Object?, AppError>>());
      expect(result.dataOrNull?.product.id, 'prod-undone');
      verify(() => repository.setProductActive('prod-undone', isActive: true))
          .called(1);
      verifyNever(
        () => repository.saveProduct(
          product: any(named: 'product'),
          isNew: any(named: 'isNew'),
          packagings: any(named: 'packagings'),
          returnableLinksByPackagingId: any(
            named: 'returnableLinksByPackagingId',
          ),
        ),
      );
    });

    test(
      'should reactivate just the packaging when the product is active '
      'but the packaging holding the barcode was individually deactivated',
      () async {
        // Arrange
        final entry = buildEntry(
          product: buildProduct(id: 'prod-live'),
          packagings: [
            buildPackaging(
              id: 'pack-inactive',
              productId: 'prod-live',
              barcode: '7750182001019',
              isActive: false,
            ),
          ],
        );
        when(() => repository.findByBarcode('7750182001019'))
            .thenAnswer((_) async => Success(entry));
        when(
          () => repository.setPackagingActive('pack-inactive', isActive: true),
        ).thenAnswer((_) async => const Success(null));

        // Act
        final result = await useCase(
          const QuickAddProductParams(
            barcode: '7750182001019',
            name: 'Gaseosa Inca Kola 500ml',
            categoryId: 'cat-1',
            price: 350,
            isChillable: false,
          ),
        );

        // Assert
        expect(result, isA<Success<Object?, AppError>>());
        verify(
          () => repository.setPackagingActive('pack-inactive', isActive: true),
        ).called(1);
      },
    );

    test('BR-04: should reject with a message naming the product when the '
        'barcode belongs to a fully active product', () async {
      // Arrange
      final entry = buildEntry(
        product: buildProduct(id: 'prod-live', name: 'Ron Cartavio'),
        packagings: [
          buildPackaging(
            id: 'pack-live',
            productId: 'prod-live',
            barcode: '7750182001019',
          ),
        ],
      );
      when(() => repository.findByBarcode('7750182001019'))
          .thenAnswer((_) async => Success(entry));

      // Act
      final result = await useCase(
        const QuickAddProductParams(
          barcode: '7750182001019',
          name: 'Otro nombre',
          categoryId: 'cat-1',
          price: 350,
          isChillable: false,
        ),
      );

      // Assert
      expect(result.errorOrNull?.code, 'BR-04');
      expect(result.errorOrNull?.message, contains('Ron Cartavio'));
      verifyNever(
        () => repository.saveProduct(
          product: any(named: 'product'),
          isNew: any(named: 'isNew'),
          packagings: any(named: 'packagings'),
          returnableLinksByPackagingId: any(
            named: 'returnableLinksByPackagingId',
          ),
        ),
      );
    });
  });

  group('BR-114: who created it, and whether it waits for review', () {
    const params = QuickAddProductParams(
      barcode: '7750182001019',
      name: 'Gaseosa Inca Kola 500ml',
      categoryId: 'cat-1',
      price: 350,
      isChillable: false,
    );

    Product saved() =>
        verify(
              () => repository.saveProduct(
                product: captureAny(named: 'product'),
                isNew: true,
                packagings: any(named: 'packagings'),
                returnableLinksByPackagingId: {},
              ),
            ).captured.single
            as Product;

    test('BR-114: a product the assistant creates is pending review and '
        'records the assistant', () async {
      // Arrange
      final assistant = signedInAssistant();
      final assistantUseCase = QuickAddProductUseCase(
        repository,
        SaveProductUseCase(repository, assistant),
        assistant,
      );

      // Act
      final result = await assistantUseCase(params);

      // Assert
      expect(result, isA<Success<Object?, AppError>>());
      final product = saved();
      expect(product.pendingReview, isTrue);
      expect(product.createdByUserId, 'user-assistant');
    });

    test('a product the administrator creates is not pending review', () async {
      // Act
      await useCase(params);

      // Assert
      final product = saved();
      expect(product.pendingReview, isFalse);
      expect(product.createdByUserId, 'user-admin');
    });

    test('BR-113: the assistant cannot reactivate a deactivated product — '
        'that is an edit, not a creation', () async {
      // Arrange
      final assistant = signedInAssistant();
      final assistantUseCase = QuickAddProductUseCase(
        repository,
        SaveProductUseCase(repository, assistant),
        assistant,
      );
      when(() => repository.findByBarcode('7750182001019')).thenAnswer(
        (_) async => Success(
          buildEntry(
            product: buildProduct(id: 'prod-undone', isActive: false),
            packagings: [
              buildPackaging(
                productId: 'prod-undone',
                barcode: '7750182001019',
              ),
            ],
          ),
        ),
      );

      // Act
      final result = await assistantUseCase(params);

      // Assert
      expect(result.errorOrNull?.code, 'BR-113');
      verifyNever(
        () => repository.setProductActive(
          any(),
          isActive: any(named: 'isActive'),
        ),
      );
    });
  });
}
