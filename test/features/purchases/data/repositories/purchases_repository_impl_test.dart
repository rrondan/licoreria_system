import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/data/datasources/purchases_local_data_source.dart';
import 'package:licoreria_system/features/purchases/data/repositories/purchases_repository_impl.dart';
import 'package:licoreria_system/features/purchases/domain/entities/handed_returnable.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_product.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_document_type.dart';
import 'package:licoreria_system/features/purchases/domain/entities/recorded_purchase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/purchases_fixtures.dart';

class _MockPurchasesLocalDataSource extends Mock
    implements PurchasesLocalDataSource {}

void main() {
  late _MockPurchasesLocalDataSource dataSource;
  late PurchasesRepositoryImpl repository;

  setUpAll(() => registerFallbackValue(PurchaseDocumentType.none));

  setUp(() {
    dataSource = _MockPurchasesLocalDataSource();
    repository = PurchasesRepositoryImpl(dataSource);
  });

  test('ADR-0033: absorbs a re-emission of the same products', () async {
    // Arrange
    final source = StreamController<List<PurchasableProduct>>();
    when(dataSource.watchPurchasableProducts).thenAnswer((_) => source.stream);
    final emitted = <List<PurchasableProduct>>[];
    final subscription = repository.watchPurchasableProducts().listen(
      emitted.add,
    );

    // Act
    // drift re-emits on every write to the table, as new lists.
    source
      ..add([buildPurchasableProduct()])
      ..add([buildPurchasableProduct()])
      ..add([buildPurchasableProduct(currentStock: 12)]);
    await pumpEventQueue();

    // Assert
    expect(emitted, [
      [buildPurchasableProduct()],
      [buildPurchasableProduct(currentStock: 12)],
    ]);
    await subscription.cancel();
    await source.close();
  });

  test('ADR-0033: passes on products that differ only in the returnables a '
      'packaging carries', () async {
    // Arrange
    final source = StreamController<List<PurchasableProduct>>();
    when(dataSource.watchPurchasableProducts).thenAnswer((_) => source.stream);
    final emitted = <List<PurchasableProduct>>[];
    final subscription = repository.watchPurchasableProducts().listen(
      emitted.add,
    );
    PurchasableProduct linked(Map<String, int> returnables) =>
        buildPurchasableProduct(
          packagings: [buildPurchasablePackaging(returnables: returnables)],
        );
    final unlinked = linked(const {});
    final bottle = linked(const {'prod-bottle': 1});

    // Act
    // A link added: only the packaging's returnables differ.
    source
      ..add([unlinked])
      ..add([bottle])
      ..add([
        linked(const {'prod-bottle': 1}),
      ]);
    await pumpEventQueue();

    // Assert
    expect(emitted, [
      [unlinked],
      [bottle],
    ]);
    await subscription.cancel();
    await source.close();
  });

  test('should pass on what the transaction refuses, as it is', () async {
    // Arrange
    const refusal = AppError.business(
      message: PurchasesStrings.needsAdministrator,
      code: 'BR-115',
      context: 'recordPurchase',
    );
    when(
      () => dataSource.recordPurchase(
        lines: any(named: 'lines'),
        documentType: any(named: 'documentType'),
        documentNumber: any(named: 'documentNumber'),
        userId: any(named: 'userId'),
        authorizedByUserId: any(named: 'authorizedByUserId'),
        supplierId: any(named: 'supplierId'),
        handedReturnables: any(named: 'handedReturnables'),
      ),
    ).thenThrow(refusal);

    // Act
    final result = await repository.recordPurchase(
      lines: const [],
      documentType: PurchaseDocumentType.none,
      documentNumber: null,
      userId: 'user-assistant',
      authorizedByUserId: null,
      supplierId: null,
      handedReturnables: const [],
    );

    // Assert
    expect(result.errorOrNull, refusal);
  });

  test('BR-127: the supplier chosen reaches the transaction', () async {
    // Arrange
    const recorded = RecordedPurchase(
      purchaseId: 'purchase-1',
      total: 0,
      products: [],
      supplierName: 'Distribuidora Demo SAC',
      handedReturnables: [],
    );
    when(
      () => dataSource.recordPurchase(
        lines: any(named: 'lines'),
        documentType: any(named: 'documentType'),
        documentNumber: any(named: 'documentNumber'),
        userId: any(named: 'userId'),
        authorizedByUserId: any(named: 'authorizedByUserId'),
        supplierId: 'supplier-1',
        handedReturnables: any(named: 'handedReturnables'),
      ),
    ).thenAnswer((_) async => recorded);

    // Act
    final result = await repository.recordPurchase(
      lines: const [],
      documentType: PurchaseDocumentType.none,
      documentNumber: null,
      userId: 'user-admin',
      authorizedByUserId: null,
      supplierId: 'supplier-1',
      handedReturnables: const [],
    );

    // Assert
    expect(result.dataOrNull, recorded);
  });

  test('BR-32: the empties handed reach the transaction', () async {
    // Arrange
    const rows = [
      HandedReturnable(
        returnableProductId: 'prod-bottle',
        carried: 24,
        count: 24,
      ),
      HandedReturnable(returnableProductId: 'prod-crate', carried: 2, count: 0),
    ];
    const recorded = RecordedPurchase(
      purchaseId: 'purchase-1',
      total: 0,
      products: [],
      supplierName: null,
      handedReturnables: [],
    );
    when(
      () => dataSource.recordPurchase(
        lines: any(named: 'lines'),
        documentType: any(named: 'documentType'),
        documentNumber: any(named: 'documentNumber'),
        userId: any(named: 'userId'),
        authorizedByUserId: any(named: 'authorizedByUserId'),
        supplierId: any(named: 'supplierId'),
        handedReturnables: rows,
      ),
    ).thenAnswer((_) async => recorded);

    // Act
    final result = await repository.recordPurchase(
      lines: const [],
      documentType: PurchaseDocumentType.none,
      documentNumber: null,
      userId: 'user-admin',
      authorizedByUserId: null,
      supplierId: null,
      handedReturnables: rows,
    );

    // Assert
    expect(result.dataOrNull, recorded);
  });
}
