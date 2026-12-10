import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/organisms.dart';

import '../../../../../support/widget_host.dart';

void main() {
  testWidgets('should submit the trimmed name and clear the field', (
    tester,
  ) async {
    final created = <String>[];
    await pumpHosted(tester, CategoryCreateField(onSubmitted: created.add));

    await tester.enterText(find.byType(TextField), '  Vinos ');
    await tester.tap(find.text(CatalogStrings.saveCategory));
    await tester.pump();

    expect(created, ['Vinos']);
    expect(find.text('  Vinos '), findsNothing);
  });

  testWidgets('ADR-0039: should submit nothing for a blank name, and say so '
      'under the field', (tester) async {
    final created = <String>[];
    await pumpHosted(tester, CategoryCreateField(onSubmitted: created.add));

    await tester.enterText(find.byType(TextField), '   ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(created, isEmpty);
    expect(
      find.descendant(
        of: find.byType(TextFormField),
        matching: find.text(CatalogStrings.categoryValidationNameRequired),
      ),
      findsOneWidget,
    );
  });
}
