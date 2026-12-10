import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/organisms.dart';

import '../../../../../support/catalog_fixtures.dart';
import '../../../../../support/widget_host.dart';

void main() {
  Future<List<String>> pump(WidgetTester tester, {int count = 3}) async {
    final renamed = <String>[];
    await pumpHosted(
      tester,
      // Its drag handle belongs to a reorderable list, as on the page.
      ReorderableListView(
        buildDefaultDragHandles: false,
        onReorderItem: (_, _) {},
        children: [
          CategoryRow(
            key: const ValueKey('cat-1'),
            category: buildCategory(),
            index: 0,
            productCount: count,
            onRenamed: renamed.add,
          ),
        ],
      ),
    );
    return renamed;
  }

  testWidgets('should count its products in words', (tester) async {
    await pump(tester, count: 1);
    expect(find.text(CatalogStrings.productCountOne), findsOneWidget);

    await pump(tester);
    expect(find.text('3 productos'), findsOneWidget);
  });

  testWidgets('should rename in place', (tester) async {
    final renamed = await pump(tester);

    await tester.tap(find.text(CatalogStrings.renameCategory));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '  Cervezas  ');
    await tester.tap(find.text(CatalogStrings.saveCategory));
    await tester.pump();

    expect(renamed, ['Cervezas']);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('should save nothing when the name did not change or she '
      'backed out', (tester) async {
    final renamed = await pump(tester);

    await tester.tap(find.text(CatalogStrings.renameCategory));
    await tester.pump();
    await tester.tap(find.text(CatalogStrings.saveCategory));
    await tester.pump();

    await tester.tap(find.text(CatalogStrings.renameCategory));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Otra');
    await tester.tap(find.text(AppStrings.cancel));
    await tester.pump();

    expect(renamed, isEmpty);
  });

  testWidgets('ADR-0039: a blank name stays open with its error under the '
      'field', (tester) async {
    final renamed = await pump(tester);

    await tester.tap(find.text(CatalogStrings.renameCategory));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.text(CatalogStrings.saveCategory));
    await tester.pump();

    expect(renamed, isEmpty);
    expect(find.byType(TextField), findsOneWidget);
    expect(
      find.text(CatalogStrings.categoryValidationNameRequired),
      findsOneWidget,
    );
  });
}
