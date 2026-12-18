import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/stock_exit_type.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/organisms.dart';

import '../../../../../support/widget_host.dart';

/// The stock exit's dialog on its own (F8, BR-62, BR-63). What saving does is
/// covered against a real database in `stock_exit_test.dart`.
void main() {
  late List<StockExitInput> submitted;
  late Future<String?> Function(StockExitInput exit) answer;

  setUp(() {
    submitted = [];
    answer = (_) async => null;
  });

  Future<void> open(WidgetTester tester, {int currentStock = 8}) async {
    await pumpHosted(
      tester,
      Builder(
        builder: (context) => FilledButton(
          onPressed: () => showStockExitDialog(
            context,
            productName: 'Gaseosa 1.5L',
            currentStock: currentStock,
            onSubmit: (exit) {
              submitted.add(exit);
              return answer(exit);
            },
          ),
          child: const Text('abrir'),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  final typeField = find.byType(DropdownButtonFormField<StockExitType>);
  final units = find.widgetWithText(TextFormField, 'Unidades que salen');
  final reason = find.widgetWithText(TextFormField, 'Motivo');
  final amount = find.widgetWithText(
    TextFormField,
    'Cobrado en efectivo (S/, opcional)',
  );

  const lines = {
    'Merma': 'Se rompió, venció o lo robaron.',
    'Autoconsumo': 'Lo consumiste tú o tu familia. No entra dinero.',
    'Salida externa': 'Se lo llevó otra persona, fuera del mostrador.',
  };

  EditableText editable(WidgetTester tester, Finder field) =>
      tester.widget<EditableText>(
        find.descendant(of: field, matching: find.byType(EditableText)),
      );

  bool isOn(WidgetTester tester, Finder field) =>
      editable(tester, field).focusNode.hasFocus;

  bool isOnType(WidgetTester tester) {
    final focused = FocusManager.instance.primaryFocus?.context;
    return focused != null &&
        find
            .ancestor(
              of: find.byElementPredicate((element) => element == focused),
              matching: typeField,
            )
            .evaluate()
            .isNotEmpty;
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, Finder field, String text) async {
    await tester.enterText(field, text);
    await tester.pump();
  }

  Future<void> choose(WidgetTester tester, String label) async {
    await tester.tap(typeField);
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  /// A valid exit of [label], with no amount.
  Future<void> fill(WidgetTester tester, [String label = 'Merma']) async {
    await choose(tester, label);
    await type(tester, units, '3');
    await type(tester, reason, 'Se rompió');
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
  }

  bool isOpen() => find.byType(AlertDialog).evaluate().isNotEmpty;

  bool isListOpen() => find.text('Autoconsumo').evaluate().isNotEmpty;

  Finder errorUnder(Finder field, String message) =>
      find.descendant(of: field, matching: find.text(message));

  group('F8: the form', () {
    testWidgets('should say the product and its stock, with the keyboard on '
        'the type and no amount', (tester) async {
      // Act
      await open(tester, currentStock: 1200);

      // Assert
      expect(find.text('Registrar salida'), findsOneWidget);
      expect(
        find.text('Gaseosa 1.5L · Stock actual: 1,200 unidades'),
        findsOneWidget,
      );
      expect(find.text('Tipo de salida'), findsOneWidget);
      expect(isOnType(tester), isTrue);
      expect(amount, findsNothing);
      final tops = [
        for (final field in [typeField, units, reason])
          tester.getTopLeft(field).dy,
      ];
      expect(tops, [...tops]..sort());
    });

    testWidgets('Tab should go from the type to the units, the reason and the '
        'amount', (tester) async {
      // Arrange
      await open(tester);
      await choose(tester, 'Salida externa');
      expect(isOnType(tester), isTrue);

      // Act & Assert
      for (final field in [units, reason, amount]) {
        await press(tester, LogicalKeyboardKey.tab);
        expect(isOn(tester, field), isTrue, reason: '$field');
      }
    });

    testWidgets('should read whole at 1366x768, whatever it says', (
      tester,
    ) async {
      // Arrange
      await loadAppFont(tester);
      answer = (_) async => CatalogStrings.stockExitEarlierDaySession;
      await open(tester);
      for (final label in lines.keys) {
        await choose(tester, label);

        // Act
        await type(tester, units, '99999');
        await type(tester, reason, 'x' * 200);
        await save(tester);

        // Assert
        for (final text
            in find
                .descendant(
                  of: find.byType(AlertDialog),
                  matching: find.byType(RichText),
                )
                .evaluate()) {
          final paragraph = text.renderObject! as RenderParagraph;
          expect(
            paragraph.didExceedMaxLines,
            isFalse,
            reason: paragraph.text.toPlainText(),
          );
        }
      }
    });
  });

  group('BR-63: the type', () {
    testWidgets('should offer the three, none chosen, and say what the chosen '
        'one means', (tester) async {
      // Arrange
      await open(tester);
      for (final line in lines.values) {
        expect(find.text(line), findsNothing);
      }

      // Act
      await tester.tap(typeField);
      await tester.pumpAndSettle();

      // Assert
      expect(
        tester
            .widgetList<DropdownMenuItem<StockExitType>>(
              find.byType(DropdownMenuItem<StockExitType>),
            )
            .map((item) => (item.child as Text).data)
            .toSet(),
        lines.keys.toSet(),
      );
      final tops = [
        for (final label in lines.keys)
          tester.getTopLeft(find.text(label).last).dy,
      ];
      expect(tops, [...tops]..sort());
      expect(find.text('Ajuste'), findsNothing);
      await press(tester, LogicalKeyboardKey.escape);

      for (final MapEntry(key: label, value: line) in lines.entries) {
        // Act
        await choose(tester, label);

        // Assert
        expect(find.text(line), findsOneWidget);
        for (final other in lines.values.where((other) => other != line)) {
          expect(find.text(other), findsNothing);
        }
      }
    });

    testWidgets('Enter and the numpad Enter should open the list and take '
        'the highlighted one, and never save', (tester) async {
      for (final key in [
        LogicalKeyboardKey.enter,
        LogicalKeyboardKey.numpadEnter,
      ]) {
        // Arrange: everything else is right, so a save would go through.
        await open(tester);
        await fill(tester);
        await choose(tester, 'Merma');
        expect(isOnType(tester), isTrue);

        // Act
        await press(tester, key);

        // Assert
        expect(submitted, isEmpty);
        expect(isListOpen(), isTrue);

        // Act
        await press(tester, LogicalKeyboardKey.arrowDown);
        await press(tester, key);

        // Assert
        expect(submitted, isEmpty);
        expect(isOpen(), isTrue);
        expect(find.text(lines['Autoconsumo']!), findsOneWidget);

        await press(tester, LogicalKeyboardKey.escape);
        expect(isOpen(), isFalse);
      }
    });

    testWidgets('Escape on the open list should close only the list', (
      tester,
    ) async {
      // Arrange
      await open(tester);
      await press(tester, LogicalKeyboardKey.enter);
      expect(isListOpen(), isTrue);

      // Act
      await press(tester, LogicalKeyboardKey.escape);

      // Assert
      expect(isListOpen(), isFalse);
      expect(isOpen(), isTrue);
    });
  });

  group('BR-01, BR-62: the units', () {
    testWidgets('a letter, a sign or a decimal cannot be typed', (
      tester,
    ) async {
      // Arrange
      await open(tester);

      // Act
      await type(tester, units, '-1a.5');

      // Assert
      expect(editable(tester, units).controller.text, '15');
    });

    testWidgets('should go from 1 to 99,999', (tester) async {
      // Arrange
      await open(tester);
      await fill(tester);

      for (final text in ['', '0', '100000']) {
        // Act
        await type(tester, units, text);
        await save(tester);

        // Assert
        expect(
          errorUnder(units, 'Escribe cuántas unidades salen, de 1 a 99,999.'),
          findsOneWidget,
          reason: text,
        );
      }
      expect(submitted, isEmpty);

      for (final text in ['1', '99999']) {
        // Act
        await type(tester, units, text);
        await save(tester);

        // Assert
        expect(submitted.single.units, int.parse(text));
        expect(isOpen(), isFalse);
        submitted.clear();
        await open(tester);
        await fill(tester);
      }
    });

    testWidgets('should say the stock after while they are valid', (
      tester,
    ) async {
      // Arrange
      await open(tester);
      final after = find.textContaining('tock después');
      expect(after, findsNothing);

      // Act & Assert
      await type(tester, units, '3');
      expect(find.text('Stock después: 5 unidades'), findsOneWidget);
      await type(tester, units, '8');
      expect(find.text('Stock después: 0 unidades'), findsOneWidget);
      for (final text in ['', '0', '100000']) {
        await type(tester, units, text);
        expect(after, findsNothing);
        expect(find.textContaining('Sale más'), findsNothing);
      }
    });

    testWidgets('BR-23: should warn when more leaves than there is, and still '
        'save', (tester) async {
      for (final (stock, left) in [(2, -1), (-5, -8), (0, -3)]) {
        // Arrange
        submitted.clear();
        await open(tester, currentStock: stock);

        // Act
        await fill(tester);

        // Assert
        final warning = find.text(
          'Sale más de lo que hay: el stock quedará en $left.',
        );
        expect(tester.widget<Text>(warning).style?.color, AppColors.warning);
        expect(find.textContaining('Stock después'), findsNothing);

        // Act
        await save(tester);

        // Assert
        expect(submitted.single.units, 3);
        expect(isOpen(), isFalse);
      }
    });
  });

  group('BR-62: the reason', () {
    testWidgets('should be required, and submitted trimmed', (tester) async {
      // Arrange
      await open(tester);
      await fill(tester);

      for (final text in ['', '   ']) {
        // Act
        await type(tester, reason, text);
        await save(tester);

        // Assert
        expect(
          errorUnder(reason, 'Escribe el motivo de la salida.'),
          findsOneWidget,
        );
      }
      expect(submitted, isEmpty);

      // Act
      await type(tester, reason, '  Se rompió al acomodar ');
      await save(tester);

      // Assert
      expect(submitted, [
        (
          type: StockExitType.shrinkage,
          units: 3,
          reason: 'Se rompió al acomodar',
          amount: null,
        ),
      ]);
    });

    testWidgets('BR-119: should stop at 200 characters', (tester) async {
      // Arrange
      await open(tester);

      // Act
      await type(tester, reason, 'x' * 201);

      // Assert
      expect(editable(tester, reason).controller.text, hasLength(200));
    });

    testWidgets('should suggest one for the chosen type', (tester) async {
      // Arrange
      await open(tester);
      String? hint() => tester
          .widget<TextField>(
            find.descendant(of: reason, matching: find.byType(TextField)),
          )
          .decoration
          ?.hintText;
      expect(hint(), 'Por ejemplo: se rompió al acomodar');

      for (final (label, expected) in [
        ('Merma', 'Por ejemplo: se rompió al acomodar'),
        ('Autoconsumo', 'Por ejemplo: almuerzo familiar'),
        ('Salida externa', 'Por ejemplo: para la fiesta del vecino'),
      ]) {
        // Act
        await choose(tester, label);

        // Assert
        expect(hint(), expected);
      }
    });
  });

  group('BR-63: what was paid', () {
    testWidgets('should be asked only for an external withdrawal', (
      tester,
    ) async {
      // Arrange
      await open(tester);

      for (final (label, isAsked) in [
        ('Merma', false),
        ('Salida externa', true),
        ('Autoconsumo', false),
      ]) {
        // Act
        await choose(tester, label);

        // Assert
        expect(amount.evaluate().isNotEmpty, isAsked, reason: label);
      }
    });

    testWidgets('BR-120: should be submitted in céntimos, and empty as '
        'nothing', (tester) async {
      for (final (text, centimos) in [
        ('', null),
        ('12.50', 1250),
        ('1,526.50', 152650),
      ]) {
        // Arrange
        submitted.clear();
        await open(tester);
        await fill(tester, 'Salida externa');
        await type(tester, amount, text);

        // Act
        await save(tester);

        // Assert
        expect(submitted, [
          (
            type: StockExitType.externalWithdrawal,
            units: 3,
            reason: 'Se rompió',
            amount: centimos,
          ),
        ]);
      }
    });

    testWidgets('should refuse zero and what cannot be read', (tester) async {
      // Arrange
      await open(tester);
      await fill(tester, 'Salida externa');

      for (final (text, message) in [
        ('0', 'Escribe cuánto te pagaron, o deja el monto vacío.'),
        ('1.526', 'Escribe un monto válido, por ejemplo 12.50 o 1,526.50.'),
      ]) {
        // Act
        await type(tester, amount, text);
        await save(tester);

        // Assert
        expect(errorUnder(amount, message), findsOneWidget);
        expect(isOn(tester, amount), isTrue);
      }
      expect(submitted, isEmpty);
    });

    testWidgets('should be emptied by another type: neither checked nor '
        'recorded, and empty when it comes back', (tester) async {
      // Arrange
      await open(tester);
      await fill(tester, 'Salida externa');
      await type(tester, amount, '1.526');

      // Act
      await choose(tester, 'Autoconsumo');
      await choose(tester, 'Salida externa');

      // Assert
      expect(editable(tester, amount).controller.text, isEmpty);

      // Act
      await type(tester, amount, '1.526');
      await choose(tester, 'Merma');
      await save(tester);

      // Assert
      expect(submitted.single.type, StockExitType.shrinkage);
      expect(submitted.single.amount, isNull);
      expect(isOpen(), isFalse);
    });
  });

  group('ADR-0039: the errors', () {
    const typeError = 'Elige el tipo de salida.';
    const unitsError = 'Escribe cuántas unidades salen, de 1 a 99,999.';
    const reasonError = 'Escribe el motivo de la salida.';

    testWidgets('should show together, give the keyboard to the first, and go '
        'as each is corrected', (tester) async {
      // Arrange
      await open(tester);
      await tester.tap(reason);
      await tester.pump();

      // Act
      await save(tester);

      // Assert
      expect(submitted, isEmpty);
      expect(errorUnder(typeField, typeError), findsOneWidget);
      expect(errorUnder(units, unitsError), findsOneWidget);
      expect(errorUnder(reason, reasonError), findsOneWidget);
      expect(isOnType(tester), isTrue);

      // Act
      await choose(tester, 'Merma');

      // Assert: the line takes its place.
      expect(find.text(typeError), findsNothing);
      expect(find.text(lines['Merma']!), findsOneWidget);
      expect(find.text(unitsError), findsOneWidget);

      // Act
      await save(tester);

      // Assert
      expect(isOn(tester, units), isTrue);

      // Act
      await type(tester, units, '3');
      expect(find.text(unitsError), findsNothing);
      await save(tester);

      // Assert
      expect(isOn(tester, reason), isTrue);

      // Act
      await type(tester, reason, 'Se rompió');

      // Assert
      expect(find.text(reasonError), findsNothing);
    });
  });

  group('saving', () {
    testWidgets('Guardar, and Enter and the numpad Enter from the units, the '
        'reason and the amount, should each save once', (tester) async {
      // Arrange
      final saves = <Future<void> Function()>[
        () => save(tester),
        for (final field in [units, reason, amount])
          for (final key in [
            LogicalKeyboardKey.enter,
            LogicalKeyboardKey.numpadEnter,
          ])
            () async {
              await tester.tap(field);
              await tester.pump();
              await press(tester, key);
            },
      ];

      for (final act in saves) {
        submitted.clear();
        await open(tester);
        await fill(tester, 'Salida externa');
        await type(tester, amount, '12.50');

        // Act
        await act();

        // Assert
        expect(submitted, hasLength(1));
        expect(isOpen(), isFalse);
      }
    });

    testWidgets('Cancelar, Enter on it and Esc should close with nothing '
        'saved', (tester) async {
      // Arrange
      final cancels = <Future<void> Function()>[
        () async {
          await tester.tap(find.text('Cancelar'));
          await tester.pumpAndSettle();
        },
        () async {
          Focus.of(tester.element(find.text('Cancelar'))).requestFocus();
          await tester.pump();
          await press(tester, LogicalKeyboardKey.enter);
        },
        () => press(tester, LogicalKeyboardKey.escape),
      ];

      for (final act in cancels) {
        await open(tester);
        await fill(tester);

        // Act
        await act();

        // Assert
        expect(isOpen(), isFalse);
      }
      expect(submitted, isEmpty);
    });

    testWidgets('should not close nor save again while it saves', (
      tester,
    ) async {
      // Arrange
      final saving = Completer<String?>();
      answer = (_) => saving.future;
      await open(tester);
      await fill(tester);
      await press(tester, LogicalKeyboardKey.enter);

      // Act
      await press(tester, LogicalKeyboardKey.enter);
      await press(tester, LogicalKeyboardKey.escape);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      // Assert
      expect(submitted, hasLength(1));
      expect(isOpen(), isTrue);
      for (final label in ['Guardar', 'Cancelar']) {
        expect(
          tester
              .widget<ButtonStyleButton>(
                find.ancestor(
                  of: find.text(label),
                  matching: find.bySubtype<ButtonStyleButton>(),
                ),
              )
              .onPressed,
          isNull,
          reason: label,
        );
      }

      // Act
      saving.complete(null);
      await tester.pumpAndSettle();

      // Assert
      expect(isOpen(), isFalse);
    });

    testWidgets('a question opened over it while it saves should stay, and the '
        'dialog close itself', (tester) async {
      // Arrange
      final saving = Completer<String?>();
      answer = (_) => saving.future;
      await open(tester);
      await fill(tester);
      await press(tester, LogicalKeyboardKey.enter);

      // Act, Assert
      await expectClosesUnderQuestion(
        tester,
        dialog: find.byType(AlertDialog),
        answerSave: () => saving.complete(null),
      );
    });

    testWidgets('the list of types should not open while it saves, by mouse '
        'or by keyboard: the answer closes the dialog', (tester) async {
      // Arrange
      final ways = <String, Future<void> Function()>{
        'mouse': () async {
          await tester.tap(typeField, warnIfMissed: false);
          await tester.pumpAndSettle();
        },
        // From the reason, back over the units to the type.
        'keyboard': () async {
          await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
          await press(tester, LogicalKeyboardKey.tab);
          await press(tester, LogicalKeyboardKey.tab);
          await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
          await press(tester, LogicalKeyboardKey.enter);
        },
      };

      for (final MapEntry(key: way, value: openList) in ways.entries) {
        final saving = Completer<String?>();
        answer = (_) => saving.future;
        submitted.clear();
        await open(tester);
        await fill(tester);
        await press(tester, LogicalKeyboardKey.enter);

        // Act
        await openList();
        saving.complete(null);
        await tester.pumpAndSettle();

        // Assert
        expect(isOpen(), isFalse, reason: way);
        expect(submitted, hasLength(1), reason: way);
      }
    });

    testWidgets('a refusal should stay above the buttons with what she typed, '
        'until she edits the amount or changes the type', (tester) async {
      // Arrange
      const refusal =
          'No hay una caja abierta para anotar el cobro. Ábrela, o deja el '
          'monto vacío.';
      answer = (_) async => refusal;
      await open(tester);
      await fill(tester, 'Salida externa');
      await type(tester, amount, '12.50');

      for (final edit in <Future<void> Function()>[
        () => type(tester, amount, ''),
        () => choose(tester, 'Merma'),
      ]) {
        // Act
        await save(tester);

        // Assert
        expect(isOpen(), isTrue);
        expect(
          tester.getRect(find.text(refusal)).bottom,
          lessThanOrEqualTo(tester.getRect(find.text('Guardar')).top),
        );
        expect(editable(tester, units).controller.text, '3');
        expect(editable(tester, reason).controller.text, 'Se rompió');

        // Act
        await edit();

        // Assert
        expect(find.text(refusal), findsNothing);
      }
      expect(submitted.map((exit) => exit.amount), [1250, null]);
    });
  });
}
