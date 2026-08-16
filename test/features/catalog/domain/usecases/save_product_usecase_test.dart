import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/save_product_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/catalog_fixtures.dart';

class _MockCatalogRepository extends Mock implements CatalogRepository {}

/// `SaveProductUseCase` — the one place INV-01, INV-02, INV-05 and INV-07 are
/// validated against the whole assembled aggregate, before the repository ever
/// opens a transaction (ADR-0004 rule 2).
void main() {
  late _MockCatalogRepository repository;
  late SaveProductUseCase useCase;

  setUp(() {
    repository = _MockCatalogRepository();
    useCase = SaveProductUseCase(repository);
    registerFallbackValue(buildProduct());
  });

  test('INV-02: rejects a product with no factor-1 packaging', () async {
    // Arrange
    final params = SaveProductParams(
      product: buildProduct(),
      isNew: true,
      packagings: [buildPackaging(factor: 12, isDefault: true)],
      returnableLinksByPackagingId: const {},
    );

    // Act
    final result = await useCase(params);

    // Assert
    expect(result, isA<Error<Object?, AppError>>());
    expect(result.errorOrNull?.code, 'INV-02');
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

  test('INV-01: rejects a product with no active default packaging', () async {
    // Arrange
    final params = SaveProductParams(
      product: buildProduct(),
      isNew: true,
      packagings: [buildPackaging(isDefault: false)],
      returnableLinksByPackagingId: const {},
    );

    // Act
    final result = await useCase(params);

    // Assert
    expect(result.errorOrNull?.code, 'INV-01');
  });

  test('INV-01: rejects a product with two active default packagings',
      () async {
    // Arrange
    final params = SaveProductParams(
      product: buildProduct(),
      isNew: true,
      packagings: [
        buildPackaging(id: 'p1', factor: 1, isDefault: true),
        buildPackaging(id: 'p2', factor: 12, isDefault: true),
      ],
      returnableLinksByPackagingId: const {},
    );

    // Act
    final result = await useCase(params);

    // Assert
    expect(result.errorOrNull?.code, 'INV-01');
  });

  test(
      'INV-01: an inactive default does not count, and does not block a '
      'valid active one', () async {
    // Arrange — the inactive packaging still carries isDefault=true from
    // before it was deactivated; only the active one should be counted.
    final params = SaveProductParams(
      product: buildProduct(),
      isNew: false,
      packagings: [
        buildPackaging(id: 'p1', factor: 1, isDefault: true, isActive: false),
        buildPackaging(id: 'p2', factor: 12, isDefault: true, isActive: true),
      ],
      returnableLinksByPackagingId: const {},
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
    ).thenAnswer((_) async => Success(buildEntry()));

    // Act
    final result = await useCase(params);

    // Assert
    expect(result, isA<Success<Object?, AppError>>());
  });

  test('INV-05: rejects a surcharge on a packaging when the product is not '
      'chillable', () async {
    // Arrange
    final params = SaveProductParams(
      product: buildProduct(isChillable: false),
      isNew: true,
      packagings: [
        buildPackaging(factor: 1, isDefault: true, chilledSurcharge: 100),
      ],
      returnableLinksByPackagingId: const {},
    );

    // Act
    final result = await useCase(params);

    // Assert
    expect(result.errorOrNull?.code, 'INV-05');
  });

  test('INV-07: rejects a returnable whose base packaging has no price',
      () async {
    // Arrange
    final params = SaveProductParams(
      product: buildProduct(isReturnable: true, isChillable: false),
      isNew: true,
      packagings: [
        buildPackaging(
          factor: 1,
          isDefault: true,
          price: null,
          type: PackagingType.purchase,
          chilledSurcharge: null,
        ),
      ],
      returnableLinksByPackagingId: const {},
    );

    // Act
    final result = await useCase(params);

    // Assert
    expect(result.errorOrNull?.code, 'INV-07');
  });

  test('should delegate to the repository once every invariant holds',
      () async {
    // Arrange
    final product = buildProduct();
    final packagings = [buildPackaging(factor: 1, isDefault: true)];
    final entry = buildEntry(product: product, packagings: packagings);
    when(
      () => repository.saveProduct(
        product: product,
        isNew: true,
        packagings: packagings,
        returnableLinksByPackagingId: const {},
      ),
    ).thenAnswer((_) async => Success(entry));

    // Act
    final result = await useCase(
      SaveProductParams(
        product: product,
        isNew: true,
        packagings: packagings,
        returnableLinksByPackagingId: const {},
      ),
    );

    // Assert
    expect(result, Success<Object?, AppError>(entry));
  });

  test('should re-propagate a repository failure without reclassifying it',
      () async {
    // Arrange
    const error = AppError.business(
      message: 'el envase enlazado no es un envase',
      code: 'INV-08',
      context: 'saveProduct',
    );
    final packagings = [buildPackaging(factor: 1, isDefault: true)];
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
    final result = await useCase(
      SaveProductParams(
        product: buildProduct(),
        isNew: true,
        packagings: packagings,
        returnableLinksByPackagingId: const {},
      ),
    );

    // Assert
    expect(result.errorOrNull, same(error));
  });
}
