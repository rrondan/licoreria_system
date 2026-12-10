import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/quick_add_bloc.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/organisms/quick_add_form.dart';

import '../../../../../support/catalog_fixtures.dart';

/// `QuickAddForm` against the state transitions `QuickAddBloc` really emits.
///
/// The text fields are `TextFormField(initialValue: …)`, and `initialValue` is
/// read **once**, when the field is created. A chained save in bulk load resets
/// the BLoC's state to a blank entry, but on screen the previous product's text
/// stayed put — so what she saw and what the BLoC would submit disagreed, and
/// the next save failed with "Escribe el nombre" over a name field that looked
/// full (first Windows walkthrough, 2026-12-08). These tests drive the form with
/// the same consecutive states the BLoC emits and read back what is on screen.
void main() {
  QuickAddReady blankEntry({
    bool chained = true,
    int saveToken = 0,
    List<ProductWithPackagings> sessionAdded = const [],
  }) => QuickAddReady(
    chained: chained,
    categories: [buildCategory()],
    barcode: null,
    name: '',
    categoryId: 'cat-1',
    priceInput: '',
    isChillable: false,
    surchargeInput: '',
    saveToken: saveToken,
    sessionAdded: sessionAdded,
  );

  /// Hosts the form the way a page does: rebuilt from the outside with
  /// whatever state the BLoC emitted last.
  Future<ValueNotifier<QuickAddReady>> pumpForm(
    WidgetTester tester,
    QuickAddReady initial,
  ) async {
    final state = ValueNotifier(initial);
    addTearDown(state.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ValueListenableBuilder<QuickAddReady>(
              valueListenable: state,
              builder: (context, value, _) => QuickAddForm(
                state: value,
                onBarcodeChanged: (_) {},
                onNameChanged: (_) {},
                onCategorySelected: (_) {},
                onPriceChanged: (_) {},
                onChillableToggled: (_) {},
                onSurchargeChanged: (_) {},
                onSubmitted: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return state;
  }

  EditableText fieldEditor(WidgetTester tester, String key) =>
      tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(EditableText),
        ),
      );

  group('after a chained save resets the entry', () {
    testWidgets('should clear what the previous product left on screen', (
      tester,
    ) async {
      // Arrange
      final state = await pumpForm(tester, blankEntry());
      await tester.enterText(
        find.byKey(const ValueKey('quick_add_barcode')),
        '7751234567890',
      );
      await tester.enterText(
        find.byKey(const ValueKey('quick_add_name')),
        'Pisco Quebranta 700ml',
      );
      await tester.enterText(
        find.byKey(const ValueKey('quick_add_price')),
        '35.00',
      );

      // Act — exactly what QuickAddBloc emits after a successful chained save.
      state.value = blankEntry(saveToken: 1, sessionAdded: [buildEntry()]);
      await tester.pumpAndSettle();

      // Assert
      expect(fieldEditor(tester, 'quick_add_barcode').controller.text, isEmpty);
      expect(fieldEditor(tester, 'quick_add_name').controller.text, isEmpty);
      expect(fieldEditor(tester, 'quick_add_price').controller.text, isEmpty);
    });

    testWidgets('should put the cursor back on the barcode, ready to scan', (
      tester,
    ) async {
      // Arrange
      final state = await pumpForm(tester, blankEntry());

      // Act
      state.value = blankEntry(saveToken: 1, sessionAdded: [buildEntry()]);
      await tester.pumpAndSettle();

      // Assert — bulk load is "walk the shop with the scanner": the next thing
      // that arrives is a scan, and a scan typed into the name field is a
      // product named after its barcode.
      expect(
        fieldEditor(tester, 'quick_add_barcode').focusNode.hasFocus,
        isTrue,
      );
    });
  });

  testWidgets('should keep her text while she is still typing', (tester) async {
    // Arrange
    final state = await pumpForm(tester, blankEntry());
    await tester.enterText(
      find.byKey(const ValueKey('quick_add_name')),
      'Pisco',
    );

    // Act — a keystroke's own state, same saveToken: nothing was saved.
    state.value = blankEntry().copyWith(name: 'Pisco');
    await tester.pumpAndSettle();

    // Assert
    expect(fieldEditor(tester, 'quick_add_name').controller.text, 'Pisco');
  });

  testWidgets('should start on the name when the barcode came from a scan', (
    tester,
  ) async {
    // Arrange & Act — BR-93: the unknown barcode is already filled in, so the
    // one thing left to type first is the name.
    await pumpForm(
      tester,
      blankEntry(chained: false).copyWith(barcode: '7751234567890'),
    );

    // Assert
    expect(fieldEditor(tester, 'quick_add_name').focusNode.hasFocus, isTrue);
  });

  // ADR-0039: the form checks its fields before the BLoC sees anything.
  group('Save with mistakes', () {
    Future<List<void>> pumpEmpty(WidgetTester tester) async {
      final submitted = <void>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: QuickAddForm(
                state: blankEntry(chained: false).copyWith(categoryId: null),
                onBarcodeChanged: (_) {},
                onNameChanged: (_) {},
                onCategorySelected: (_) {},
                onPriceChanged: (_) {},
                onChillableToggled: (_) {},
                onSurchargeChanged: (_) {},
                onSubmitted: () => submitted.add(null),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return submitted;
    }

    testWidgets('should show every error at once and not submit', (
      tester,
    ) async {
      // Arrange
      final submitted = await pumpEmpty(tester);

      // Act
      await tester.tap(find.byKey(const ValueKey('quick_add_submit')));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(CatalogStrings.validationNameRequired), findsOneWidget);
      expect(
        find.text(CatalogStrings.validationCategoryRequired),
        findsOneWidget,
      );
      expect(find.text(CatalogStrings.validationPriceInvalid), findsOneWidget);
      expect(submitted, isEmpty);
    });

    testWidgets('should put each error under its own field', (tester) async {
      // Arrange
      await pumpEmpty(tester);

      // Act
      await tester.tap(find.byKey(const ValueKey('quick_add_submit')));
      await tester.pumpAndSettle();

      // Assert
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('quick_add_name')),
          matching: find.text(CatalogStrings.validationNameRequired),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('quick_add_price')),
          matching: find.text(CatalogStrings.validationPriceInvalid),
        ),
        findsOneWidget,
      );
    });

    testWidgets('should move the keyboard to the name, the first field in '
        'error', (tester) async {
      // Arrange
      await pumpEmpty(tester);

      // Act
      await tester.tap(find.byKey(const ValueKey('quick_add_submit')));
      await tester.pumpAndSettle();

      // Assert
      expect(fieldEditor(tester, 'quick_add_name').focusNode.hasFocus, isTrue);
    });

    testWidgets('PR #8 review S7: should move the keyboard to the first '
        'category when only the category is missing', (tester) async {
      // Arrange
      await pumpEmpty(tester);
      await tester.enterText(find.byKey(const ValueKey('quick_add_name')), 'X');
      await tester.enterText(
        find.byKey(const ValueKey('quick_add_price')),
        '5',
      );

      // Act
      await tester.tap(find.byKey(const ValueKey('quick_add_submit')));
      await tester.pumpAndSettle();

      // Assert
      final focused = FocusManager.instance.primaryFocus!.context!;
      expect(
        find.ancestor(
          of: find.byElementPredicate((element) => element == focused),
          matching: find.byKey(const ValueKey('quick_add_category_cat-1')),
        ),
        findsOneWidget,
      );
    });

    testWidgets('PR #8 review S13: should show nothing red before the first '
        'Save', (tester) async {
      // Arrange
      await pumpEmpty(tester);
      final name = find.byKey(const ValueKey('quick_add_name'));

      // Act — typing and erasing is not a press of Save.
      await tester.enterText(name, 'X');
      await tester.enterText(name, '');
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(CatalogStrings.validationNameRequired), findsNothing);
    });

    testWidgets('PR #8 review S13: should clear an error the moment it is '
        'fixed', (tester) async {
      // Arrange
      await pumpEmpty(tester);
      await tester.tap(find.byKey(const ValueKey('quick_add_submit')));
      await tester.pumpAndSettle();

      // Act
      await tester.enterText(
        find.byKey(const ValueKey('quick_add_name')),
        'Pisco Quebranta',
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(CatalogStrings.validationNameRequired), findsNothing);
      expect(
        find.text(CatalogStrings.validationCategoryRequired),
        findsOneWidget,
      );
    });
  });
}
