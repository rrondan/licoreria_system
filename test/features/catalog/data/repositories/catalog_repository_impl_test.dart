import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/data/datasources/catalog_local_data_source.dart';
import 'package:licoreria_system/features/catalog/data/repositories/catalog_repository_impl.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/stock_exit_type.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/catalog_fixtures.dart';

class _MockCatalogLocalDataSource extends Mock
    implements CatalogLocalDataSource {}

/// The repository, against a mocked datasource.
///
/// It has two jobs and this file is about both: **deduplicate the reactive read**
/// (ADR-0033) and **re-propagate failures without reclassifying them** (ADR-0006
/// rule 4). Everything else it does is forwarding, which is why it is thin.
void main() {
  late _MockCatalogLocalDataSource dataSource;
  late CatalogRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(buildProduct());
    registerFallbackValue(<Object>[]);
    registerFallbackValue(<String, List<Object>>{});
  });

  setUp(() {
    dataSource = _MockCatalogLocalDataSource();
    repository = CatalogRepositoryImpl(dataSource);
  });

  group('watchCatalog', () {
    test('ADR-0033: should absorb a re-emission whose contents did not change', () async {
      // Arrange
      // Exactly what drift's `watch()` does: it re-emits on every write to a
      // watched table, including one that leaves the rows identical. The spike
      // measured four emissions where three were correct.
      final entries = [buildEntry()];
      when(() => dataSource.watchCatalog()).thenAnswer(
        (_) => Stream.fromIterable([
          entries,
          [buildEntry()],
          [buildEntry(product: buildProduct(currentStock: 47))],
        ]),
      );

      // Act
      final emissions = await repository.watchCatalog().toList();

      // Assert
      // Two, not three. A bare `.distinct()` would have absorbed nothing at all,
      // because `List ==` in Dart is identity.
      expect(emissions, hasLength(2));
      expect(emissions.last.single.product.currentStock, 47);
    });

    test('should still emit when the data genuinely changed', () async {
      // Arrange
      when(() => dataSource.watchCatalog()).thenAnswer(
        (_) => Stream.fromIterable([
          [
            buildEntry(packagings: [buildPackaging(price: 400)]),
          ],
          [
            buildEntry(packagings: [buildPackaging(price: 450)]),
          ],
        ]),
      );

      // Act
      final emissions = await repository.watchCatalog().toList();

      // Assert
      // The risk ADR-0033 takes on is a comparator that is too loose, because it
      // produces a UI that does not update — silent, and investigated in the wrong
      // layer.
      expect(emissions, hasLength(2));
    });

    test(
      'should not swallow the first emission even when it is empty',
      () async {
        // Arrange
        when(
          () => dataSource.watchCatalog(),
        ).thenAnswer((_) => Stream.fromIterable([<ProductWithPackagings>[]]));

        // Act
        final emissions = await repository.watchCatalog().toList();

        // Assert
        // "No products yet" and "still loading" are different screens.
        expect(emissions, hasLength(1));
        expect(emissions.single, isEmpty);
      },
    );
  });

  group('findReturnableLinks', () {
    test('should wrap the stored links in Success', () async {
      // Arrange
      final links = {
        'pack-1': [buildReturnableLink()],
      };
      when(() => dataSource.findReturnableLinks('prod-1'))
          .thenAnswer((_) async => links);

      // Act
      final result = await repository.findReturnableLinks('prod-1');

      // Assert
      expect(result.dataOrNull, links);
    });

    test(
      'ADR-0006 rule 4: should re-propagate the error without reclassifying',
      () async {
        // Arrange
        const original = AppError.persistence(
          message: 'mensaje ya resuelto',
          code: '5',
          context: 'findReturnableLinks',
        );
        when(() => dataSource.findReturnableLinks(any())).thenThrow(original);

        // Act
        final result = await repository.findReturnableLinks('prod-1');

        // Assert
        expect(result.errorOrNull, original);
      },
    );
  });

  group('findPackagingsLinkingTo', () {
    test('should wrap the linking packagings in Success', () async {
      // Arrange
      final linking = [buildEntry()];
      when(() => dataSource.findPackagingsLinkingTo('prod-crate'))
          .thenAnswer((_) async => linking);

      // Act
      final result = await repository.findPackagingsLinkingTo('prod-crate');

      // Assert
      expect(result.dataOrNull, linking);
    });

    test(
      'ADR-0006 rule 4: should re-propagate the error without reclassifying',
      () async {
        // Arrange
        const original = AppError.persistence(
          message: 'mensaje ya resuelto',
          code: '5',
          context: 'findPackagingsLinkingTo',
        );
        when(() => dataSource.findPackagingsLinkingTo(any()))
            .thenThrow(original);

        // Act
        final result = await repository.findPackagingsLinkingTo('prod-crate');

        // Assert
        expect(result.errorOrNull, original);
      },
    );
  });

  group('findByBarcode', () {
    test('should wrap a found product in Success', () async {
      // Arrange
      final entry = buildEntry();
      when(() => dataSource.findByBarcode('7750182001019'))
          .thenAnswer((_) async => entry);

      // Act
      final result = await repository.findByBarcode('7750182001019');

      // Assert
      expect(result, Success<ProductWithPackagings?, AppError>(entry));
    });

    test('should wrap a miss in Success with null, not in an error', () async {
      // Arrange
      when(() => dataSource.findByBarcode(any())).thenAnswer((_) async => null);

      // Act
      final result = await repository.findByBarcode('0000000000000');

      // Assert
      // Not found is a normal outcome. Modelling it as a failure would make the
      // BLoC treat an unknown barcode — which is how the catalog gets built in
      // practice (BR-93) — as something going wrong.
      expect(result, isA<Success<ProductWithPackagings?, AppError>>());
      expect(result.dataOrNull, isNull);
    });

    test(
      'ADR-0006 rule 4: should re-propagate the error without reclassifying',
      () async {
        // Arrange
        const original = AppError.persistence(
          message: 'mensaje ya resuelto',
          code: '2067',
          context: 'findByBarcode',
        );
        when(() => dataSource.findByBarcode(any())).thenThrow(original);

        // Act
        final result = await repository.findByBarcode('7750182001019');

        // Assert
        // Classification belongs to the datasource. A repository that knew
        // `SqliteException` would have to be rewritten when Phase 6 adds Supabase,
        // which is precisely what ADR-0006 exists to prevent.
        expect(result.errorOrNull, same(original));
        expect(result.errorOrNull?.code, '2067');
      },
    );

    test('should not degrade an error into a null result', () async {
      // Arrange
      when(() => dataSource.findByBarcode(any())).thenThrow(
        const AppError.persistence(message: 'x', code: null, context: null),
      );

      // Act
      final result = await repository.findByBarcode('7750182001019');

      // Assert
      // Prohibition 5. The reference project's two history slices dissolved every
      // failure into an empty list, which made corrupted data indistinguishable
      // from no data — and here it would make a database failure look like an
      // unknown barcode.
      expect(result, isA<Error<ProductWithPackagings?, AppError>>());
      expect(result.dataOrNull, isNull);
    });
  });

  group('saveProduct', () {
    test('should wrap the datasource result in Success', () async {
      // Arrange
      final entry = buildEntry();
      when(
        () => dataSource.saveProduct(
          product: any(named: 'product'),
          isNew: any(named: 'isNew'),
          packagings: any(named: 'packagings'),
          returnableLinksByPackagingId: any(
            named: 'returnableLinksByPackagingId',
          ),
        ),
      ).thenAnswer((_) async => entry);

      // Act
      final result = await repository.saveProduct(
        product: entry.product,
        isNew: true,
        packagings: entry.packagings,
        returnableLinksByPackagingId: const {},
      );

      // Assert
      expect(result, Success<ProductWithPackagings, AppError>(entry));
    });

    test(
      'should re-propagate the datasource error without reclassifying',
      () async {
        // Arrange
        const original = AppError.business(
          message: 'el envase enlazado no es un envase',
          code: 'INV-08',
          context: 'saveProduct',
        );
        when(
          () => dataSource.saveProduct(
            product: any(named: 'product'),
            isNew: any(named: 'isNew'),
            packagings: any(named: 'packagings'),
            returnableLinksByPackagingId: any(
              named: 'returnableLinksByPackagingId',
            ),
          ),
        ).thenThrow(original);

        // Act
        final result = await repository.saveProduct(
          product: buildProduct(),
          isNew: true,
          packagings: [buildPackaging()],
          returnableLinksByPackagingId: const {},
        );

        // Assert
        expect(result.errorOrNull, same(original));
      },
    );
  });

  group('setProductActive', () {
    test('should forward to the datasource and wrap success', () async {
      // Arrange
      when(() => dataSource.setProductActive('prod-1', isActive: false))
          .thenAnswer((_) async {});

      // Act
      final result = await repository.setProductActive(
        'prod-1',
        isActive: false,
      );

      // Assert
      expect(result, isA<Success<void, AppError>>());
      verify(() => dataSource.setProductActive('prod-1', isActive: false))
          .called(1);
    });
  });

  group('setPackagingActive', () {
    test('should forward to the datasource and wrap success', () async {
      // Arrange
      when(() => dataSource.setPackagingActive('pack-1', isActive: true))
          .thenAnswer((_) async {});

      // Act
      final result = await repository.setPackagingActive(
        'pack-1',
        isActive: true,
      );

      // Assert
      expect(result, isA<Success<void, AppError>>());
    });
  });

  group('watchCategories', () {
    test('ADR-0033: should deduplicate re-emissions the same way watchCatalog '
        'does', () async {
      // Arrange
      final category = buildCategory();
      when(() => dataSource.watchCategories()).thenAnswer(
        (_) => Stream.fromIterable([
          [category],
          [buildCategory()],
        ]),
      );

      // Act
      final emissions = await repository.watchCategories().toList();

      // Assert
      expect(emissions, hasLength(1));
    });
  });

  group('createCategory', () {
    test('should wrap the datasource result in Success', () async {
      // Arrange
      final category = buildCategory();
      when(() => dataSource.createCategory(category))
          .thenAnswer((_) async => category);

      // Act
      final result = await repository.createCategory(category);

      // Assert
      expect(result, Success<Category, AppError>(category));
    });
  });

  group('renameCategory', () {
    test('should forward id and name to the datasource', () async {
      // Arrange
      when(() => dataSource.renameCategory('cat-1', 'Ron'))
          .thenAnswer((_) async {});

      // Act
      final result = await repository.renameCategory('cat-1', 'Ron');

      // Assert
      expect(result, isA<Success<void, AppError>>());
      verify(() => dataSource.renameCategory('cat-1', 'Ron')).called(1);
    });
  });

  group('reorderCategories', () {
    test('should forward the ordered id list to the datasource', () async {
      // Arrange
      when(() => dataSource.reorderCategories(['cat-2', 'cat-1']))
          .thenAnswer((_) async {});

      // Act
      final result = await repository.reorderCategories(['cat-2', 'cat-1']);

      // Assert
      expect(result, isA<Success<void, AppError>>());
    });
  });

  group('recordStocktake', () {
    test('BR-65: should forward the count and answer the difference', () async {
      // Arrange
      when(() => dataSource.recordStocktake('p1', 30))
          .thenAnswer((_) async => 22);

      // Act
      final result = await repository.recordStocktake('p1', 30);

      // Assert
      expect(
        result,
        isA<Success<int, AppError>>().having((r) => r.data, 'difference', 22),
      );
    });

    test(
      'BR-65: should re-propagate a failure without reclassifying',
      () async {
        // Arrange
        const failure = AppError.business(
          message: 'x',
          code: 'BR-65',
          context: 'recordStocktake',
        );
        when(() => dataSource.recordStocktake('p1', 30)).thenThrow(failure);

        // Act
        final result = await repository.recordStocktake('p1', 30);

        // Assert
        expect(
          result,
          isA<Error<int, AppError>>().having((r) => r.error, 'error', failure),
        );
      },
    );
  });

  group('recordStockExit', () {
    Future<Result<int, AppError>> record() => repository.recordStockExit(
      productId: 'p1',
      type: StockExitType.externalWithdrawal,
      units: 3,
      reason: 'Para la fiesta del vecino',
      amount: 1250,
      userId: 'user-admin',
    );

    Future<int> stored() => dataSource.recordStockExit(
      productId: 'p1',
      type: StockExitType.externalWithdrawal,
      units: 3,
      reason: 'Para la fiesta del vecino',
      amount: 1250,
      userId: 'user-admin',
    );

    test('BR-60: should forward the exit and answer the stock left', () async {
      // Arrange
      when(stored).thenAnswer((_) async => 5);

      // Act
      final result = await record();

      // Assert
      expect(
        result,
        isA<Success<int, AppError>>().having((r) => r.data, 'stock', 5),
      );
    });

    test(
      'BR-20: should re-propagate a failure without reclassifying',
      () async {
        // Arrange
        const failure = AppError.business(
          message: 'x',
          code: 'BR-20',
          context: 'recordStockExit',
        );
        when(stored).thenThrow(failure);

        // Act
        final result = await record();

        // Assert
        expect(
          result,
          isA<Error<int, AppError>>().having((r) => r.error, 'error', failure),
        );
      },
    );
  });
}
