import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/presentation/widgets/organisms/create_admin_form.dart';

import '../../../../../support/widget_host.dart';

/// ADR-0039 on the first administrator's form.
void main() {
  Future<List<(String, String, String)>> pump(WidgetTester tester) async {
    final submitted = <(String, String, String)>[];
    await pumpHosted(
      tester,
      CreateAdminFormFields(
        isSaving: false,
        onSubmitted: (name, pin, confirmation) =>
            submitted.add((name, pin, confirmation)),
      ),
    );
    return submitted;
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> save(WidgetTester tester) async {
    await tester.tap(
      find.widgetWithText(FilledButton, UsersStrings.createAdmin),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('should show every error under its field, and send nothing', (
    tester,
  ) async {
    // Arrange
    final submitted = await pump(tester);
    await tester.enterText(field(UsersStrings.pinLabel), '12');

    // Act
    await save(tester);

    // Assert
    expect(
      find.descendant(
        of: field(UsersStrings.nameLabel),
        matching: find.text(UsersStrings.validationNameRequired),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: field(UsersStrings.pinLabel),
        matching: find.text(UsersStrings.validationPinFormat),
      ),
      findsOneWidget,
    );
    expect(submitted, isEmpty);
  });

  testWidgets('should say under the second PIN that the two differ', (
    tester,
  ) async {
    // Arrange
    final submitted = await pump(tester);
    await tester.enterText(field(UsersStrings.nameLabel), 'Rosa');
    await tester.enterText(field(UsersStrings.pinLabel), '1234');
    await tester.enterText(field(UsersStrings.pinConfirmationLabel), '4321');

    // Act
    await save(tester);

    // Assert
    expect(
      find.descendant(
        of: field(UsersStrings.pinConfirmationLabel),
        matching: find.text(UsersStrings.validationPinMismatch),
      ),
      findsOneWidget,
    );
    expect(submitted, isEmpty);
  });

  testWidgets('should send what she typed once every field is right', (
    tester,
  ) async {
    // Arrange
    final submitted = await pump(tester);
    await tester.enterText(field(UsersStrings.nameLabel), 'Rosa');
    await tester.enterText(field(UsersStrings.pinLabel), '1234');
    await tester.enterText(field(UsersStrings.pinConfirmationLabel), '1234');

    // Act
    await save(tester);

    // Assert
    expect(submitted, [('Rosa', '1234', '1234')]);
  });
}
