import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/product_outbox_payload.dart';
import 'package:licoreria_system/features/catalog/data/datasources/catalog_outbox_serializer.dart';

import '../../support/catalog_fixtures.dart';
import '../../support/test_database.dart';

/// The one source of the `products` payload's shape (ADR-0029). The catalog
/// writes a product through its serializer and the purchase writes its cost
/// through this builder: a product row of another shape breaks Phase 6's sync.
void main() {
  final everyFieldSet = buildProduct(
    id: 'prod-9',
    name: 'Pisco Quebranta 700ml',
    categoryId: 'cat-9',
    currentStock: -7,
    reorderLevel: 3,
    averageCost: 2890,
    isReturnable: true,
    isChillable: false,
    isActive: false,
    pendingReview: true,
    createdByUserId: 'user-9',
    createdAt: 101,
    updatedAt: 102,
    deletedAt: 103,
  );
  final nullablesNull = buildProduct(
    id: 'prod-8',
    name: 'Agua San Luis 625ml',
    categoryId: 'cat-8',
    currentStock: 24,
    reorderLevel: 6,
    averageCost: 0,
    isReturnable: false,
    isChillable: true,
    isActive: true,
    pendingReview: false,
    createdByUserId: null,
    createdAt: 201,
    updatedAt: 202,
    deletedAt: null,
  );

  test('should give the map the catalog writes, nullable fields set', () {
    expect(
      ProductOutboxPayload.of(everyFieldSet),
      CatalogOutboxSerializer.product(everyFieldSet),
    );
  });

  test('should give the map the catalog writes, nullable fields null', () {
    expect(
      ProductOutboxPayload.of(nullablesNull),
      CatalogOutboxSerializer.product(nullablesNull),
    );
  });

  test('should carry every column of products, each from its own field', () {
    // Arrange
    final db = openTestDatabase();
    addTearDown(db.close);
    final columns = {
      for (final column in db.productsTable.$columns)
        column.$name.replaceAllMapped(
          RegExp('_([a-z0-9])'),
          (match) => match.group(1)!.toUpperCase(),
        ),
    };

    // Act
    final payload = ProductOutboxPayload.of(everyFieldSet);

    // Assert
    expect(payload.keys.toSet(), columns);
    expect(payload, {
      'id': 'prod-9',
      'name': 'Pisco Quebranta 700ml',
      'categoryId': 'cat-9',
      'currentStock': -7,
      'reorderLevel': 3,
      'averageCost': 2890,
      'isReturnable': true,
      'isChillable': false,
      'isActive': false,
      'pendingReview': true,
      'createdByUserId': 'user-9',
      'createdAt': 101,
      'updatedAt': 102,
      'deletedAt': 103,
    });
  });
}
