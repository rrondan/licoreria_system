import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/presentation/widgets/organisms/recover_pin_form.dart';

import '../../../../../support/widget_host.dart';

/// ADR-0039 on the PIN recovery form (BR-116).
void main() {
  Future<List<String>> pump(WidgetTester tester) async {
    final codes = <String>[];
    await pumpHosted(
      tester,
      RecoverPinFormFields(
        isSaving: false,
        onSubmitted: (code, _, _) => codes.add(code),
        onCancelled: () {},
      ),
    );
    return codes;
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  testWidgets('should say under the code that it is incomplete, and send '
      'nothing', (tester) async {
    // Arrange
    final codes = await pump(tester);
    await tester.enterText(field(UsersStrings.recoveryCodeLabel), 'RECU-PE');
    await tester.enterText(field(UsersStrings.newPinLabel), '1234');
    await tester.enterText(field(UsersStrings.pinConfirmationLabel), '1234');

    // Act
    await tester.tap(find.widgetWithText(FilledButton, UsersStrings.recover));
    await tester.pumpAndSettle();

    // Assert
    expect(
      find.descendant(
        of: field(UsersStrings.recoveryCodeLabel),
        matching: find.text(UsersStrings.validationRecoveryCodeFormat),
      ),
      findsOneWidget,
    );
    expect(codes, isEmpty);
  });

  testWidgets('should send a complete code with matching PINs', (tester) async {
    // Arrange
    final codes = await pump(tester);
    await tester.enterText(
      field(UsersStrings.recoveryCodeLabel),
      'RECUPERA2345',
    );
    await tester.enterText(field(UsersStrings.newPinLabel), '1234');
    await tester.enterText(field(UsersStrings.pinConfirmationLabel), '1234');

    // Act
    await tester.tap(find.widgetWithText(FilledButton, UsersStrings.recover));
    await tester.pumpAndSettle();

    // Assert
    expect(codes, ['RECU-PERA-2345']);
  });
}
