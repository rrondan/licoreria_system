import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_returnable.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/organisms/packaging_dialog.dart';

import '../../../../../support/catalog_fixtures.dart';
import '../../../../../support/widget_host.dart';

/// The packaging dialog on its own, for what the PR #8 review found in it.
/// Its ADR-0039 errors are covered through the product form, in
/// `product_form_page_test.dart`.
void main() {
  final crateA = buildProduct(id: 'prod-a', name: 'Jaba A', isReturnable: true);
  final crateB = buildProduct(id: 'prod-b', name: 'Jaba B', isReturnable: true);

  /// Opens the dialog and returns what it popped with, once it closes.
  Future<List<(Packaging, List<PackagingReturnable>)?>> open(
    WidgetTester tester, {
    required Packaging existing,
    List<PackagingReturnable> links = const [],
  }) async {
    final popped = <(Packaging, List<PackagingReturnable>)?>[];
    await pumpHosted(
      tester,
      Builder(
        builder: (context) => FilledButton(
          onPressed: () async => popped.add(
            await showPackagingDialog(
              context,
              productId: existing.productId,
              productIsChillable: true,
              returnableProducts: [crateA, crateB],
              existing: existing,
              existingLinks: links,
            ),
          ),
          child: const Text('abrir'),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    return popped;
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text(CatalogStrings.savePackaging));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.descendant(
    of: find.byType(AlertDialog),
    matching: find.widgetWithText(TextFormField, label),
  );

  testWidgets('PR #8 review S1: should save a price of S/ 1,000 or more '
      'untouched', (tester) async {
    // Arrange
    final popped = await open(
      tester,
      existing: buildPackaging(
        id: 'p-box',
        name: 'Caja x12',
        factor: 12,
        price: 125000,
        isDefault: false,
      ),
    );

    // Act
    await save(tester);

    // Assert
    expect(popped.single?.$1.price, 125000);
  });

  testWidgets('PR #8 review S3: removing a link should not hand its values to '
      'the next one', (tester) async {
    // Arrange
    final popped = await open(
      tester,
      existing: buildPackaging(
        id: 'p-crate',
        name: 'Jaba x12',
        factor: 12,
        isDefault: false,
      ),
      links: [
        buildReturnableLink(
          id: 'link-a',
          packagingId: 'p-crate',
          returnableProductId: 'prod-a',
          quantity: 2,
        ),
        buildReturnableLink(
          id: 'link-b',
          packagingId: 'p-crate',
          returnableProductId: 'prod-b',
          quantity: 5,
        ),
      ],
    );

    // Act
    await tester.tap(find.byIcon(Icons.remove_circle_outline).first);
    await tester.pumpAndSettle();

    // Assert — what she sees is what is saved.
    expect(
      find.descendant(
        of: field(CatalogStrings.returnableQuantityLabel),
        matching: find.text('5'),
      ),
      findsOneWidget,
    );
    expect(find.text('Jaba B'), findsOneWidget);
    await save(tester);
    final links = popped.single!.$2;
    expect(links.single.returnableProductId, 'prod-b');
    expect(links.single.quantity, 5);
  });

  testWidgets('PR #8 review S4: the factor should take digits only, six at '
      'most', (tester) async {
    // Arrange
    await open(
      tester,
      existing: buildPackaging(
        id: 'p-box',
        name: 'Caja x12',
        factor: 12,
        isDefault: false,
      ),
    );

    // Act
    await tester.enterText(field(CatalogStrings.factorLabel), '+0x1234567');

    // Assert
    expect(
      find.descendant(
        of: field(CatalogStrings.factorLabel),
        matching: find.text('012345'),
      ),
      findsOneWidget,
    );
  });
}
