import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/organisms.dart';

import '../../../../../support/widget_host.dart';

/// The stocktake's dialog on its own (BR-65). What saving does is covered
/// against a real database in `stocktake_test.dart`.
void main() {
  late List<int> submitted;
  late Future<String?> Function(int units) answer;

  setUp(() {
    submitted = [];
    answer = (_) async => null;
  });

  Future<void> open(WidgetTester tester, {int currentStock = 22}) async {
    await pumpHosted(
      tester,
      Builder(
        builder: (context) => FilledButton(
          onPressed: () => showStocktakeDialog(
            context,
            productName: 'Gaseosa 1.5L',
            currentStock: currentStock,
            onSubmit: (units) {
              submitted.add(units);
              return answer(units);
            },
          ),
          child: const Text('abrir'),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  final field = find.byType(TextFormField);

  String typed(WidgetTester tester) =>
      tester.widget<EditableText>(find.byType(EditableText)).controller.text;

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(field, text);
    await tester.pump();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text(CatalogStrings.saveStocktake));
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pumpAndSettle();
  }

  bool isOpen() => find.byType(AlertDialog).evaluate().isNotEmpty;

  testWidgets('BR-01: should show the product, its stock in units and an empty '
      'focused field', (tester) async {
    // Act
    await open(tester, currentStock: 1200);

    // Assert
    expect(find.text('Contar stock'), findsOneWidget);
    expect(
      find.text('Gaseosa 1.5L · Stock actual: 1,200 unidades'),
      findsOneWidget,
    );
    expect(find.text('Unidades contadas'), findsOneWidget);
    final editable = tester.widget<EditableText>(find.byType(EditableText));
    expect(editable.controller.text, isEmpty);
    expect(editable.focusNode.hasFocus, isTrue);
    expect(find.textContaining('Jaba'), findsNothing);
    expect(find.textContaining('Caja'), findsNothing);
  });

  testWidgets('BR-65: should say the difference as she types', (tester) async {
    // Arrange
    await open(tester);

    // Act & Assert
    expect(find.textContaining('iferencia'), findsNothing);
    await type(tester, '30');
    expect(find.text('Diferencia: +8'), findsOneWidget);
    await type(tester, '19');
    expect(find.text('Diferencia: -3'), findsOneWidget);
    await type(tester, '22');
    expect(find.text('Sin diferencia'), findsOneWidget);
    await type(tester, '100000');
    expect(find.textContaining('iferencia'), findsNothing);
    await type(tester, '');
    expect(find.textContaining('iferencia'), findsNothing);
  });

  testWidgets('BR-23, BR-65: should count up from a negative stock', (
    tester,
  ) async {
    // Arrange
    await open(tester, currentStock: -5);

    // Act
    await type(tester, '20');

    // Assert
    expect(find.text('Diferencia: +25'), findsOneWidget);
  });

  testWidgets('ADR-0039: a sign or a decimal cannot be typed', (tester) async {
    // Arrange
    await open(tester);

    // Act
    await type(tester, '-1.5');

    // Assert
    expect(typed(tester), '15');
  });

  testWidgets('ADR-0039: should refuse an empty or too large count under the '
      'field, and submit nothing', (tester) async {
    // Arrange
    await open(tester);

    for (final text in ['', '100000']) {
      // Act
      await type(tester, text);
      await save(tester);

      // Assert
      expect(
        find.descendant(
          of: field,
          matching: find.text(CatalogStrings.validationCountInvalid),
        ),
        findsOneWidget,
      );
      expect(isOpen(), isTrue);
    }
    expect(submitted, isEmpty);
  });

  testWidgets('ADR-0039: Guardar, Enter and the numpad Enter should each save '
      'once', (tester) async {
    // Arrange
    final saves = <Future<void> Function()>[
      () => save(tester),
      () => press(tester, LogicalKeyboardKey.enter),
      () => press(tester, LogicalKeyboardKey.numpadEnter),
    ];

    for (final act in saves) {
      submitted.clear();
      await open(tester);
      await type(tester, '30');

      // Act
      await act();

      // Assert
      expect(submitted, [30]);
      expect(isOpen(), isFalse);
    }
  });

  testWidgets('a question opened over it while it saves should stay, and the '
      'dialog close itself', (tester) async {
    // Arrange
    final saving = Completer<String?>();
    answer = (_) => saving.future;
    await open(tester);
    await type(tester, '30');
    await save(tester);

    // Act, Assert
    await expectClosesUnderQuestion(
      tester,
      dialog: find.byType(AlertDialog),
      answerSave: () => saving.complete(null),
    );
  });

  testWidgets('ADR-0039: Cancelar and Esc should close with nothing saved', (
    tester,
  ) async {
    // Arrange
    final cancels = <Future<void> Function()>[
      () async {
        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();
      },
      () => press(tester, LogicalKeyboardKey.escape),
    ];

    for (final act in cancels) {
      await open(tester);
      await type(tester, '30');

      // Act
      await act();

      // Assert
      expect(isOpen(), isFalse);
    }
    expect(submitted, isEmpty);
  });

  testWidgets('ADR-0039: Enter on a focused Cancelar should cancel', (
    tester,
  ) async {
    // Arrange
    await open(tester);
    await type(tester, '30');
    Focus.of(tester.element(find.text('Cancelar'))).requestFocus();
    await tester.pump();

    // Act
    await press(tester, LogicalKeyboardKey.enter);

    // Assert
    expect(isOpen(), isFalse);
    expect(submitted, isEmpty);
  });

  testWidgets('ADR-0039: while saving, a second Enter and Esc should do '
      'nothing', (tester) async {
    // Arrange
    final saving = Completer<String?>();
    answer = (_) => saving.future;
    await open(tester);
    await type(tester, '30');
    await press(tester, LogicalKeyboardKey.enter);

    // Act
    await press(tester, LogicalKeyboardKey.enter);
    await press(tester, LogicalKeyboardKey.escape);

    // Assert
    expect(submitted, [30]);
    expect(isOpen(), isTrue);

    // Act
    saving.complete(null);
    await tester.pumpAndSettle();

    // Assert
    expect(isOpen(), isFalse);
  });

  testWidgets('ADR-0039: a refused save should keep the dialog open with the '
      'message above its buttons and what she typed', (tester) async {
    // Arrange
    answer = (_) async => 'No se pudo guardar.';
    await open(tester);
    await type(tester, '30');

    // Act
    await save(tester);

    // Assert
    expect(isOpen(), isTrue);
    expect(typed(tester), '30');
    final message = tester.getRect(find.text('No se pudo guardar.'));
    final button = tester.getRect(find.byType(FilledButton).last);
    expect(message.bottom, lessThanOrEqualTo(button.top));
  });
}
