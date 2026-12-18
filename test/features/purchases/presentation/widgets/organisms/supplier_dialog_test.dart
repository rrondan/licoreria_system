import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/entities/supplier.dart';
import 'package:licoreria_system/features/purchases/presentation/widgets/organisms.dart';

import '../../../../../support/purchases_fixtures.dart';
import '../../../../../support/widget_host.dart';

/// The supplier dialog — BR-127, BR-122, ADR-0039.
void main() {
  late List<SupplierInput> sent;
  late Future<String?> Function(SupplierInput) answer;
  String? returned;
  late bool closed;

  setUp(() {
    sent = [];
    answer = (_) async => null;
    returned = null;
    closed = false;
  });

  Future<void> open(WidgetTester tester, {Supplier? supplier}) async {
    await pumpHosted(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            returned = await showSupplierDialog(
              context,
              supplier: supplier,
              onSubmit: (input) {
                sent.add(input);
                return answer(input);
              },
            );
            closed = true;
          },
          child: const Text('abrir'),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  String textOf(WidgetTester tester, String label) =>
      tester.widget<TextFormField>(field(label)).controller!.text;

  Future<void> type(WidgetTester tester, String label, String text) async {
    await tester.enterText(field(label), text);
    await tester.pump();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text(PurchasesStrings.supplierSave));
    await tester.pumpAndSettle();
  }

  testWidgets('a new one shows its title, the four fields and their hints', (
    tester,
  ) async {
    // Act
    await open(tester);

    // Assert
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(PurchasesStrings.newSupplier),
      ),
      findsOneWidget,
    );
    for (final label in [
      PurchasesStrings.supplierNameLabel,
      PurchasesStrings.supplierRucLabel,
      PurchasesStrings.supplierPhoneLabel,
      PurchasesStrings.supplierNotesLabel,
    ]) {
      expect(field(label), findsOneWidget, reason: label);
    }
    expect(find.text(PurchasesStrings.rucHint), findsOneWidget);
    expect(find.text(PurchasesStrings.supplierNotesHint), findsOneWidget);
    // The name has the keyboard.
    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: field(PurchasesStrings.supplierNameLabel),
              matching: find.byType(EditableText),
            ),
          )
          .focusNode
          .hasFocus,
      isTrue,
    );
  });

  testWidgets('"Editar" shows its title and what the supplier has', (
    tester,
  ) async {
    // Act
    await open(
      tester,
      supplier: buildSupplier(
        ruc: '20000000001',
        phone: '900 000 000',
        notes: 'Trae los martes',
      ),
    );

    // Assert
    expect(find.text(PurchasesStrings.editSupplier), findsOneWidget);
    expect(
      textOf(tester, PurchasesStrings.supplierNameLabel),
      'Distribuidora Demo SAC',
    );
    expect(textOf(tester, PurchasesStrings.supplierRucLabel), '20000000001');
    expect(textOf(tester, PurchasesStrings.supplierPhoneLabel), '900 000 000');
    expect(
      textOf(tester, PurchasesStrings.supplierNotesLabel),
      'Trae los martes',
    );
  });

  testWidgets('ADR-0039: an empty name is told under its field on save, '
      'nothing is sent, and the error goes as she types', (tester) async {
    // Arrange
    await open(tester);

    // Act
    await save(tester);

    // Assert
    expect(find.text(PurchasesStrings.supplierNameRequired), findsOneWidget);
    expect(sent, isEmpty);

    // Act
    await type(tester, PurchasesStrings.supplierNameLabel, 'D');

    // Assert
    expect(find.text(PurchasesStrings.supplierNameRequired), findsNothing);
  });

  testWidgets('BR-122: a RUC of ten digits, or with a wrong check digit, is '
      'told under its field', (tester) async {
    // Arrange
    await open(tester);
    await type(tester, PurchasesStrings.supplierNameLabel, 'Distribuidora');

    // Act
    await type(tester, PurchasesStrings.supplierRucLabel, '2000000000');
    await save(tester);

    // Assert
    expect(find.text(AppStrings.rucLength), findsOneWidget);

    // Act
    await type(tester, PurchasesStrings.supplierRucLabel, '20000000002');

    // Assert
    expect(find.text(AppStrings.rucInvalid), findsOneWidget);
    expect(sent, isEmpty);
  });

  testWidgets('the RUC takes digits only, and no more than eleven', (
    tester,
  ) async {
    // Arrange
    await open(tester);

    // Act
    await type(tester, PurchasesStrings.supplierRucLabel, '2a0b000000001');

    // Assert
    expect(textOf(tester, PurchasesStrings.supplierRucLabel), '20000000001');

    // Act
    await type(tester, PurchasesStrings.supplierRucLabel, '200000000017');

    // Assert
    expect(textOf(tester, PurchasesStrings.supplierRucLabel), '20000000001');
  });

  testWidgets('BR-119: the name holds 60, the phone 20 and the note 200', (
    tester,
  ) async {
    // Arrange
    await open(tester);

    // Act
    await type(tester, PurchasesStrings.supplierNameLabel, 'n' * 70);
    await type(tester, PurchasesStrings.supplierPhoneLabel, '9' * 30);
    await type(tester, PurchasesStrings.supplierNotesLabel, 'x' * 210);

    // Assert
    expect(textOf(tester, PurchasesStrings.supplierNameLabel), 'n' * 60);
    expect(textOf(tester, PurchasesStrings.supplierPhoneLabel), '9' * 20);
    expect(textOf(tester, PurchasesStrings.supplierNotesLabel), 'x' * 200);
  });

  testWidgets('"Guardar" sends what she typed, trimmed, closes, and gives '
      'back the name saved', (tester) async {
    // Arrange
    await open(tester);
    await type(tester, PurchasesStrings.supplierNameLabel, ' Bebidas Andinas ');
    await type(tester, PurchasesStrings.supplierRucLabel, '20000000001');
    await type(tester, PurchasesStrings.supplierPhoneLabel, '900 000 000');
    await type(tester, PurchasesStrings.supplierNotesLabel, ' Trae los martes');

    // Act
    await save(tester);

    // Assert
    expect(sent, [
      (
        name: 'Bebidas Andinas',
        ruc: '20000000001',
        phone: '900 000 000',
        notes: 'Trae los martes',
      ),
    ]);
    expect(find.byType(AlertDialog), findsNothing);
    expect(returned, 'Bebidas Andinas');
  });

  testWidgets('Enter saves', (tester) async {
    // Arrange
    await open(tester);
    await type(tester, PurchasesStrings.supplierNameLabel, 'Bebidas Andinas');

    // Act
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    // Assert
    expect(sent, hasLength(1));
    expect(returned, 'Bebidas Andinas');
  });

  testWidgets('a refusal shows above the buttons, and what she typed stays', (
    tester,
  ) async {
    // Arrange
    answer = (_) async => 'Ya hay un proveedor llamado Bebidas Andinas.';
    await open(tester);
    await type(tester, PurchasesStrings.supplierNameLabel, 'Bebidas Andinas');
    await type(tester, PurchasesStrings.supplierPhoneLabel, '900 000 000');

    // Act
    await save(tester);

    // Assert
    expect(
      find.text('Ya hay un proveedor llamado Bebidas Andinas.'),
      findsOneWidget,
    );
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      textOf(tester, PurchasesStrings.supplierNameLabel),
      'Bebidas Andinas',
    );
    expect(textOf(tester, PurchasesStrings.supplierPhoneLabel), '900 000 000');
  });

  testWidgets('"Cancelar" closes without sending anything', (tester) async {
    // Arrange
    await open(tester);
    await type(tester, PurchasesStrings.supplierNameLabel, 'Bebidas Andinas');

    // Act
    await tester.tap(find.text(AppStrings.cancel));
    await tester.pumpAndSettle();

    // Assert
    expect(sent, isEmpty);
    expect(closed, isTrue);
    expect(returned, isNull);
  });

  testWidgets('a question opened over it while it saves stays, and the dialog '
      'closes itself and gives back the name', (tester) async {
    // Arrange
    final pending = Completer<String?>();
    answer = (_) => pending.future;
    await open(tester);
    await type(tester, PurchasesStrings.supplierNameLabel, 'Bebidas Andinas');
    await save(tester);

    // Act, Assert
    await expectClosesUnderQuestion(
      tester,
      dialog: find.byType(AlertDialog),
      answerSave: () => pending.complete(null),
    );
    expect(returned, 'Bebidas Andinas');
  });

  testWidgets('while it saves, "Guardar" reads "Guardando…" and neither '
      'button can be pressed', (tester) async {
    // Arrange
    final pending = Completer<String?>();
    answer = (_) => pending.future;
    await open(tester);
    await type(tester, PurchasesStrings.supplierNameLabel, 'Bebidas Andinas');

    // Act
    await tester.tap(find.text(PurchasesStrings.supplierSave));
    await tester.pump();

    // Assert
    final saving = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, PurchasesStrings.supplierSaving),
    );
    final cancel = tester.widget<TextButton>(
      find.widgetWithText(TextButton, AppStrings.cancel),
    );
    expect(saving.onPressed, isNull);
    expect(cancel.onPressed, isNull);

    // Act
    pending.complete(null);
    await tester.pumpAndSettle();

    // Assert
    expect(find.byType(AlertDialog), findsNothing);
  });
}
