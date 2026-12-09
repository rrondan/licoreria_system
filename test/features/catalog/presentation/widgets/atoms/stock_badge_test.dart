import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/atoms.dart';

import '../../../../../support/catalog_fixtures.dart';
import '../../../../../support/widget_host.dart';

/// The pill agrees with the "Por reponer" chip (BR-64, PR #3 review S1).
void main() {
  Future<void> pump(
    WidgetTester tester, {
    required int stock,
    bool isActive = true,
  }) => pumpHosted(
    tester,
    StockBadge(
      product: buildProduct(
        currentStock: stock,
        reorderLevel: 12,
        isActive: isActive,
      ),
    ),
  );

  testWidgets('should say low stock at the reorder level', (tester) async {
    await pump(tester, stock: 12);

    expect(find.text(CatalogStrings.belowReorderLevel), findsOneWidget);
  });

  testWidgets('should say out of stock at zero', (tester) async {
    await pump(tester, stock: 0);

    expect(find.text(CatalogStrings.outOfStock), findsOneWidget);
  });

  testWidgets('should show nothing for healthy stock', (tester) async {
    await pump(tester, stock: 13);

    expect(find.byType(Text), findsNothing);
  });

  testWidgets('should show nothing for an inactive product at its level', (
    tester,
  ) async {
    await pump(tester, stock: 12, isActive: false);

    expect(find.byType(Text), findsNothing);
  });

  testWidgets('should show negative stock even on an inactive product', (
    tester,
  ) async {
    await pump(tester, stock: -3, isActive: false);

    expect(find.text(CatalogStrings.negativeStock), findsOneWidget);
  });
}
