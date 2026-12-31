import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/organisms.dart';

import '../../../../../support/catalog_fixtures.dart';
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

  Future<void> open(
    WidgetTester tester, {
    int currentStock = 22,
    List<Packaging> countablePacks = const [],
  }) async {
    await pumpHosted(
      tester,
      Builder(
        builder: (context) => FilledButton(
          onPressed: () => showStocktakeDialog(
            context,
            productName: 'Gaseosa 1.5L',
            currentStock: currentStock,
            countablePacks: countablePacks,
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

  testWidgets('BR-65: with no countable pack there should be no total', (
    tester,
  ) async {
    // Arrange
    await open(tester);

    // Act
    await type(tester, '30');

    // Assert
    expect(find.textContaining('Total:'), findsNothing);
  });

  group('in packs (BR-65)', () {
    Packaging pack(int factor, {String? name}) => buildPackaging(
      id: 'pack-$factor',
      name: name ?? 'Caja x$factor',
      factor: factor,
      barcode: null,
      isDefault: false,
    );
    final box = pack(20);
    final sixPack = pack(6, name: 'Six-pack');

    Finder labelled(Finder label) =>
        find.ancestor(of: label, matching: find.byType(TextFormField));
    Finder packField(String name) => labelled(find.text(name));
    final looseUnits = labelled(find.text(CatalogStrings.looseUnitsLabel));

    Future<void> typeIn(WidgetTester tester, Finder field, String text) async {
      await tester.enterText(field, text);
      await tester.pumpAndSettle();
    }

    EditableText input(WidgetTester tester, Finder field) =>
        tester.widget<EditableText>(
          find.descendant(of: field, matching: find.byType(EditableText)),
        );

    List<String> typedIn(WidgetTester tester) => [
      for (final input in tester.widgetList<EditableText>(
        find.byType(EditableText),
      ))
        input.controller.text,
    ];

    /// What each field's label says, from top to bottom.
    List<String> labels(WidgetTester tester) => [
      for (final element in field.evaluate())
        tester
            .widgetList<Text>(
              find.descendant(
                of: find.byWidget(element.widget),
                matching: find.byType(Text),
              ),
            )
            .map((text) => text.data)
            .join(),
    ];

    testWidgets('should have an empty field per pack and one for the loose '
        'units, the first focused', (tester) async {
      // Act
      await open(tester, countablePacks: [pack(1200), box, sixPack]);

      // Assert
      expect(labels(tester), [
        'Caja x1200 (1,200 u.)',
        'Caja x20 (20 u.)',
        'Six-pack (6 u.)',
        'Unidades sueltas',
      ]);
      final tops = [
        for (var i = 0; i < 4; i++) tester.getRect(field.at(i)).top,
      ];
      expect(tops, [...tops]..sort());
      expect(typedIn(tester), ['', '', '', '']);
      expect(input(tester, field.first).focusNode.hasFocus, isTrue);
      expect(find.text(CatalogStrings.countedUnitsLabel), findsNothing);
      expect(find.textContaining('Total:'), findsNothing);
      expect(find.textContaining('iferencia'), findsNothing);
    });

    testWidgets('BR-119: every field should take digits only, six at most', (
      tester,
    ) async {
      // Arrange
      await open(tester, countablePacks: [box]);

      for (final each in [packField('Caja x20'), looseUnits]) {
        // Act & Assert
        await typeIn(tester, each, '-1.5');
        expect(input(tester, each).controller.text, '15');
        await typeIn(tester, each, '12345678');
        expect(input(tester, each).controller.text, '123456');
      }
    });

    testWidgets('should add up the packs and the loose units, and say the '
        'difference', (tester) async {
      // Arrange
      await open(tester, countablePacks: [box, sixPack]);

      // Act & Assert: one field alone counts, the empty ones as 0.
      await typeIn(tester, packField('Caja x20'), '20');
      expect(find.text('Total: 400 unidades'), findsOneWidget);
      expect(find.text('Diferencia: +378'), findsOneWidget);

      await typeIn(tester, looseUnits, '7');
      expect(find.text('Total: 407 unidades'), findsOneWidget);
      expect(find.text('Diferencia: +385'), findsOneWidget);
      expect(
        tester.getRect(find.text('Diferencia: +385')).top,
        greaterThanOrEqualTo(
          tester.getRect(find.text('Total: 407 unidades')).bottom,
        ),
      );

      await typeIn(tester, packField('Caja x20'), '');
      await typeIn(tester, packField('Six-pack'), '2');
      expect(find.text('Total: 19 unidades'), findsOneWidget);
      expect(find.text('Diferencia: -3'), findsOneWidget);

      await typeIn(tester, looseUnits, '10');
      expect(find.text('Total: 22 unidades'), findsOneWidget);
      expect(find.text('Sin diferencia'), findsOneWidget);

      await typeIn(tester, packField('Six-pack'), '');
      await typeIn(tester, looseUnits, '0');
      expect(find.text('Total: 0 unidades'), findsOneWidget);
      expect(find.text('Diferencia: -22'), findsOneWidget);

      await typeIn(tester, looseUnits, '');
      expect(find.textContaining('Total:'), findsNothing);
      expect(find.textContaining('iferencia'), findsNothing);
    });

    testWidgets('should say the difference up to the limit, and only the total '
        'past it', (tester) async {
      // Arrange
      await open(tester, currentStock: 0, countablePacks: [box]);
      await typeIn(tester, packField('Caja x20'), '4999');

      // Act & Assert
      await typeIn(tester, looseUnits, '19');
      expect(find.text('Total: 99,999 unidades'), findsOneWidget);
      expect(find.text('Diferencia: +99,999'), findsOneWidget);

      await typeIn(tester, looseUnits, '20');
      expect(find.text('Total: 100,000 unidades'), findsOneWidget);
      expect(find.textContaining('iferencia'), findsNothing);
    });

    const enters = [LogicalKeyboardKey.enter, LogicalKeyboardKey.numpadEnter];
    final emptyMessage = find.text(CatalogStrings.validationCountEmpty);
    final overLimitMessage = find.text(CatalogStrings.stocktakeOverLimit);
    final saveButton = find.widgetWithText(
      FilledButton,
      CatalogStrings.saveStocktake,
    );
    final cancelButton = find.widgetWithText(
      TextButton,
      CatalogStrings.cancelStocktake,
    );

    bool hasKeyboard(WidgetTester tester, Finder field) =>
        input(tester, field).focusNode.hasFocus;

    Future<void> focusButton(WidgetTester tester, String text) async {
      Focus.of(tester.element(find.text(text))).requestFocus();
      await tester.pump();
    }

    /// Whole on screen, between the fields that scroll and the buttons.
    void expectAboveButtons(WidgetTester tester, Finder message) {
      final rect = tester.getRect(message);
      final fields = tester.getRect(find.byType(SingleChildScrollView));
      expect(rect.top, greaterThanOrEqualTo(fields.bottom));
      expect(rect.bottom, lessThanOrEqualTo(tester.getRect(saveButton).top));
      expect(tester.getRect(saveButton).bottom, lessThan(768));
    }

    testWidgets('ADR-0039: should refuse a count with every field empty under '
        'the first, until any field has a number', (tester) async {
      // Arrange
      await open(tester, countablePacks: [box, sixPack]);
      await tester.tap(looseUnits);

      // Act
      await save(tester);

      // Assert
      expect(
        find.descendant(of: field.first, matching: emptyMessage),
        findsOneWidget,
      );
      expect(emptyMessage, findsOneWidget);
      expect(hasKeyboard(tester, field.first), isTrue);
      expect(submitted, isEmpty);

      // Act
      await typeIn(tester, looseUnits, '0');

      // Assert
      expect(emptyMessage, findsNothing);

      // Act
      await save(tester);

      // Assert
      expect(submitted, [0]);
      expect(isOpen(), isFalse);
    });

    testWidgets('BR-65: should refuse a total over the limit above the '
        'buttons, until it is not', (tester) async {
      // Arrange
      await open(tester, countablePacks: [box]);
      await typeIn(tester, field.first, '4999');
      await typeIn(tester, looseUnits, '20');
      expect(overLimitMessage, findsNothing);

      // Act
      await save(tester);

      // Assert
      expect(submitted, isEmpty);
      expect(overLimitMessage, findsOneWidget);
      expectAboveButtons(tester, overLimitMessage);

      // Act & Assert: still over, then at the limit, then over again.
      await typeIn(tester, looseUnits, '21');
      expect(overLimitMessage, findsOneWidget);
      await typeIn(tester, looseUnits, '19');
      expect(overLimitMessage, findsNothing);
      await typeIn(tester, looseUnits, '20');
      expect(overLimitMessage, findsNothing);

      // Act & Assert: it goes too when every field is emptied.
      await save(tester);
      expect(overLimitMessage, findsOneWidget);
      await typeIn(tester, looseUnits, '');
      await typeIn(tester, field.first, '');
      expect(overLimitMessage, findsNothing);

      // Act & Assert
      await typeIn(tester, looseUnits, '99999');
      await save(tester);
      expect(submitted, [99999]);
    });

    testWidgets('ADR-0039: Enter should go from field to field, and save on '
        'the last', (tester) async {
      for (final enter in enters) {
        // Arrange
        submitted.clear();
        await open(tester, countablePacks: [box, sixPack]);
        await typeIn(tester, field.first, '20');

        // Act & Assert
        await press(tester, enter);
        expect(hasKeyboard(tester, field.at(1)), isTrue);
        await press(tester, enter);
        expect(hasKeyboard(tester, looseUnits), isTrue);
        expect(submitted, isEmpty);

        await typeIn(tester, looseUnits, '7');
        await press(tester, enter);
        expect(submitted, [407]);
        expect(isOpen(), isFalse);
      }
    });

    testWidgets('ADR-0039: holding Enter should move one field, and not save', (
      tester,
    ) async {
      for (final enter in enters) {
        // Arrange
        await open(tester, countablePacks: [box, sixPack]);
        await typeIn(tester, field.first, '20');

        // Act
        await tester.sendKeyDownEvent(enter);
        await tester.pumpAndSettle();
        for (var i = 0; i < 3; i++) {
          // Taken: one that is not reaches Windows, which ends the typing.
          expect(await tester.sendKeyRepeatEvent(enter), isTrue);
          await tester.pumpAndSettle();
        }
        await tester.sendKeyUpEvent(enter);
        await tester.pumpAndSettle();

        // Assert
        expect(hasKeyboard(tester, field.at(1)), isTrue);
        expect(submitted, isEmpty);
        await press(tester, LogicalKeyboardKey.escape);
      }
    });

    testWidgets('ADR-0039: Enter should press the focused button, and do '
        'nothing after a click on an empty part', (tester) async {
      for (final enter in enters) {
        // Arrange
        submitted.clear();
        await open(tester, countablePacks: [box]);
        await typeIn(tester, field.first, '20');

        // Act & Assert
        await tester.tap(
          find.text(CatalogStrings.stocktakeTitle),
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();
        expect(hasKeyboard(tester, field.first), isFalse);
        await press(tester, enter);
        expect(submitted, isEmpty);
        expect(isOpen(), isTrue);

        // Act & Assert
        await focusButton(tester, CatalogStrings.saveStocktake);
        await press(tester, enter);
        expect(submitted, [400]);
        expect(isOpen(), isFalse);

        // Act & Assert
        await open(tester, countablePacks: [box]);
        await typeIn(tester, field.first, '20');
        await focusButton(tester, CatalogStrings.cancelStocktake);
        await press(tester, enter);
        expect(submitted, [400]);
        expect(isOpen(), isFalse);
      }
    });

    testWidgets('Tab should follow the fields, then the buttons', (
      tester,
    ) async {
      // Arrange
      await open(tester, countablePacks: [box, sixPack]);

      // Act & Assert
      for (var i = 1; i < 3; i++) {
        await press(tester, LogicalKeyboardKey.tab);
        expect(hasKeyboard(tester, field.at(i)), isTrue);
      }
      for (final text in [
        CatalogStrings.cancelStocktake,
        CatalogStrings.saveStocktake,
      ]) {
        await press(tester, LogicalKeyboardKey.tab);
        expect(Focus.of(tester.element(find.text(text))).hasFocus, isTrue);
      }
    });

    testWidgets('ADR-0039: while it saves nothing should save again or close '
        'it, and a refusal should keep every field', (tester) async {
      // Arrange
      final saving = Completer<String?>();
      answer = (_) => saving.future;
      await open(tester, countablePacks: [box]);
      await typeIn(tester, field.first, '20');
      await typeIn(tester, looseUnits, '7');
      await press(tester, LogicalKeyboardKey.enter);

      // Act
      await press(tester, LogicalKeyboardKey.enter);
      await press(tester, LogicalKeyboardKey.escape);

      // Assert
      expect(submitted, [407]);
      expect(isOpen(), isTrue);
      expect(tester.widget<FilledButton>(saveButton).enabled, isFalse);
      expect(tester.widget<TextButton>(cancelButton).enabled, isFalse);

      // Act
      saving.complete('No se pudo guardar.');
      await tester.pumpAndSettle();

      // Assert
      expect(typedIn(tester), ['20', '7']);
      expectAboveButtons(tester, find.text('No se pudo guardar.'));

      // Act: one message at a time.
      await typeIn(tester, looseUnits, '100000');
      await save(tester);

      // Assert
      expect(find.text('No se pudo guardar.'), findsNothing);
      expect(overLimitMessage, findsOneWidget);
    });

    // From here on the app's font is loaded, and it stays loaded: these go
    // last.
    testWidgets('ADR-0038: three packs should be read whole with no '
        'scrolling', (tester) async {
      // Arrange
      await loadAppFont(tester);
      await open(tester, countablePacks: [pack(24), box, sixPack]);

      // Act
      await typeIn(tester, looseUnits, '7');

      // Assert
      final scroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(SingleChildScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(scroll.position.maxScrollExtent, 0);
      final view = tester.getRect(find.byType(SingleChildScrollView));
      for (final each in [
        for (var i = 0; i < 4; i++) field.at(i),
        find.text('Total: 7 unidades'),
        find.text('Diferencia: -15'),
      ]) {
        final rect = tester.getRect(each);
        expect(rect.top, greaterThanOrEqualTo(view.top));
        expect(rect.bottom, lessThanOrEqualTo(view.bottom));
      }
      expect(tester.getRect(saveButton).bottom, lessThan(768));
      expect(tester.getRect(cancelButton).bottom, lessThan(768));
    });

    testWidgets('ADR-0038, ADR-0039: with twelve packs the messages and the '
        'buttons should stay in view', (tester) async {
      // Arrange
      await loadAppFont(tester);
      answer = (_) async => 'No se pudo guardar.';
      await open(
        tester,
        countablePacks: [
          for (var factor = 13; factor > 1; factor--) pack(factor),
        ],
      );
      final view = find.byType(SingleChildScrollView);
      expect(
        tester.getRect(field.last).bottom,
        greaterThan(tester.getRect(view).bottom),
      );
      expect(tester.getRect(saveButton).bottom, lessThan(768));

      // Act: every field empty, from the last one.
      input(tester, field.last).focusNode.requestFocus();
      await tester.pumpAndSettle();
      expect(isInSight(tester, field.first), isFalse);
      await save(tester);

      // Assert
      expect(isInSight(tester, field.first), isTrue);
      expect(isInSight(tester, emptyMessage), isTrue);

      // Act & Assert
      await typeIn(tester, field.first, '10000');
      await save(tester);
      expectAboveButtons(tester, overLimitMessage);

      // Act & Assert
      await typeIn(tester, field.first, '1');
      await save(tester);
      expect(submitted, [13]);
      expectAboveButtons(tester, find.text('No se pudo guardar.'));
    });

    testWidgets('BR-119: the longest name should leave its factor whole', (
      tester,
    ) async {
      // Arrange
      await loadAppFont(tester);
      final longName = 'Caja de cartón '.padRight(60, 'W');
      await open(tester, countablePacks: [pack(1200, name: longName)]);
      final factor = find.textContaining('(1,200 u.)');

      void expectWhole() {
        final frame = tester.getRect(field.first);
        final rect = tester.getRect(factor);
        expect(rect.left, greaterThan(frame.left));
        expect(rect.right, lessThan(frame.right));
        final text = tester.renderObject<RenderParagraph>(
          find.descendant(of: factor, matching: find.byType(RichText)),
        );
        expect(
          text.size.width,
          greaterThanOrEqualTo(text.getMaxIntrinsicWidth(double.infinity)),
        );
        expect(text.didExceedMaxLines, isFalse);
      }

      // Act & Assert: over the border while it has the keyboard, inside the
      // empty field without it, and over the border again once filled.
      expectWhole();
      await tester.tap(looseUnits);
      await tester.pumpAndSettle();
      expectWhole();
      await typeIn(tester, field.first, '20');
      expectWhole();
    });
  });
}
