import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/features/store/constants/store_strings.dart';
import 'package:licoreria_system/features/store/domain/entities/store.dart';
import 'package:licoreria_system/features/store/domain/entities/store_settings.dart';
import 'package:licoreria_system/features/store/presentation/widgets/organisms/store_form.dart';

import '../../../../../support/store_fixtures.dart';
import '../../../../../support/widget_host.dart';

/// What the form promises whoever shows it. What each page does with it is in
/// the tests of the pages.
void main() {
  late List<Store> submitted;
  late int timesEdited;

  setUp(() {
    submitted = [];
    timesEdited = 0;
  });

  Future<void> pumpForm(
    WidgetTester tester, {
    required StoreSettings settings,
    bool isSaving = false,
    String? errorMessage,
    String? notice,
  }) => pumpHosted(
    tester,
    SingleChildScrollView(
      child: StoreForm(
        settings: settings,
        submitLabel: StoreStrings.save,
        isSaving: isSaving,
        onSubmitted: submitted.add,
        onEdited: () => timesEdited++,
        errorMessage: errorMessage,
        notice: notice,
      ),
    ),
  );

  Finder field(String label) => find.widgetWithText(TextField, label);

  Future<void> pressEnterIn(WidgetTester tester, String label) async {
    await tester.showKeyboard(field(label));
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
  }

  testWidgets('should start with the stored data and submit it with '
      'Enter', (tester) async {
    // Arrange
    await pumpForm(tester, settings: buildStoreSettings(store: buildStore()));

    // Act
    await pressEnterIn(tester, StoreStrings.rucLabel);

    // Assert
    expect(submitted, [buildStore()]);
    expect(timesEdited, 0);
  });

  testWidgets('BR-121: should submit nothing while something is missing, and '
      'say what under each field', (tester) async {
    // Arrange
    await pumpForm(tester, settings: buildStoreSettings());

    // Act
    await tester.tap(find.widgetWithText(FilledButton, StoreStrings.save));
    await tester.pump();

    // Assert
    expect(submitted, isEmpty);
    expect(find.text(StoreStrings.tradeNameRequired), findsOneWidget);
    expect(find.text(AppStrings.rucLength), findsOneWidget);
    expect(find.text(StoreStrings.addressRequired), findsOneWidget);
    expect(find.text(StoreStrings.categoryRequired), findsOneWidget);
  });

  testWidgets('should not submit twice while it saves', (tester) async {
    // Arrange
    await pumpForm(
      tester,
      settings: buildStoreSettings(store: buildStore()),
      isSaving: true,
    );

    // Act
    await pressEnterIn(tester, StoreStrings.rucLabel);

    // Assert
    expect(submitted, isEmpty);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, StoreStrings.saving),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('BR-11: should submit the cutoff in force when a cash session '
      'locked it', (tester) async {
    // Arrange — open on the screen when the first session was opened.
    await pumpForm(tester, settings: buildStoreSettings(store: buildStore()));
    await tester.tap(find.text('5:00 a. m.'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('7:00 a. m.').last);
    await tester.pumpAndSettle();
    expect(timesEdited, greaterThan(0));
    await pumpForm(
      tester,
      settings: buildStoreSettings(store: buildStore(), canChangeCutoff: false),
    );

    // Act
    await pressEnterIn(tester, StoreStrings.rucLabel);

    // Assert
    expect(find.text('5:00 a. m.'), findsOneWidget);
    expect(submitted, [buildStore()]);
  });

  testWidgets('a refusal should be shown in place of the notice', (
    tester,
  ) async {
    await pumpForm(
      tester,
      settings: buildStoreSettings(store: buildStore()),
      errorMessage: StoreStrings.cutoffLocked,
      notice: StoreStrings.saved,
    );

    expect(find.text(StoreStrings.cutoffLocked), findsOneWidget);
    expect(find.text(StoreStrings.saved), findsNothing);
  });
}
