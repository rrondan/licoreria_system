import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/organisms.dart';

import '../../../../../support/catalog_fixtures.dart';
import '../../../../../support/widget_host.dart';

void main() {
  final entries = [
    buildEntry(
      product: buildProduct(id: 'b', name: 'Agua Cielo 625ml'),
    ),
    buildEntry(
      product: buildProduct(id: 'a', name: 'Gaseosa Inca Kola'),
    ),
  ];

  testWidgets('should say the session is empty', (tester) async {
    await pumpHosted(
      tester,
      BulkLoadSessionList(entries: const [], canUndo: false, onUndo: () {}),
    );

    expect(find.text(CatalogStrings.bulkLoadSessionEmpty), findsOneWidget);
  });

  testWidgets('should mark the newest entry and undo it', (tester) async {
    var undone = 0;
    await pumpHosted(
      tester,
      BulkLoadSessionList(
        entries: entries,
        canUndo: true,
        onUndo: () => undone++,
      ),
    );

    expect(find.text('Agua Cielo 625ml'), findsOneWidget);
    expect(find.text('Gaseosa Inca Kola'), findsOneWidget);
    expect(find.text(CatalogStrings.bulkLoadLatest), findsOneWidget);

    await tester.tap(find.text(CatalogStrings.bulkLoadUndo));
    expect(undone, 1);
  });

  testWidgets('should not offer undo when there is nothing to undo', (
    tester,
  ) async {
    await pumpHosted(
      tester,
      BulkLoadSessionList(entries: entries, canUndo: false, onUndo: () {}),
    );

    final undo = tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text(CatalogStrings.bulkLoadUndo),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    );
    expect(undo.onPressed, isNull);
    expect(find.text(CatalogStrings.bulkLoadLatest), findsNothing);
  });
}
