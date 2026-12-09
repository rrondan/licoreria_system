import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/organisms.dart';

import '../../../../../support/catalog_fixtures.dart';
import '../../../../../support/widget_host.dart';

/// PR #3 review B1: ↑ ↓ scroll the selected row into view by arithmetic, so
/// the rows must be exactly as tall as the arithmetic says — deep in a real
/// catalog, not just in the twelve-product demo.
void main() {
  final entries = [
    for (var i = 0; i < 80; i++)
      buildEntry(
        product: buildProduct(id: 'p$i', name: 'Producto $i'),
      ),
  ];

  Future<ValueNotifier<String?>> pumpTable(WidgetTester tester) async {
    final selected = ValueNotifier<String?>(null);
    addTearDown(selected.dispose);
    await pumpHosted(
      tester,
      ValueListenableBuilder<String?>(
        valueListenable: selected,
        builder: (context, id, _) => CatalogTable(
          entries: entries,
          selectedProductId: id,
          categoryNameOf: (_) => 'Cerveza',
          emptyMessage: '',
          onSelected: (_) {},
          onOpened: (_) {},
        ),
      ),
    );
    return selected;
  }

  void expectInView(WidgetTester tester, String name) {
    final list = tester.getRect(find.byType(ListView));
    final row = tester.getRect(find.text(name));
    expect(row.top, greaterThanOrEqualTo(list.top), reason: '$name above');
    expect(row.bottom, lessThanOrEqualTo(list.bottom), reason: '$name below');
  }

  testWidgets('should keep a row deep in the list in view going down', (
    tester,
  ) async {
    final selected = await pumpTable(tester);

    for (final index in [20, 45, 70, 79]) {
      selected.value = 'p$index';
      await tester.pumpAndSettle();
      expectInView(tester, 'Producto $index');
    }
  });

  testWidgets('should keep the row in view going back up', (tester) async {
    final selected = await pumpTable(tester);
    selected.value = 'p79';
    await tester.pumpAndSettle();

    selected.value = 'p40';
    await tester.pumpAndSettle();

    expectInView(tester, 'Producto 40');
  });
}
