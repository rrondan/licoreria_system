import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/store/store_presence.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/store/constants/store_strings.dart';
import 'package:licoreria_system/features/store/domain/entities/nrus_category.dart';
import 'package:licoreria_system/features/store/domain/entities/store_settings.dart';
import 'package:licoreria_system/features/store/domain/usecases/save_store_usecase.dart';
import 'package:licoreria_system/features/store/presentation/bloc/store_bloc.dart';
import 'package:licoreria_system/features/store/presentation/pages/store_setup_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/store_fixtures.dart';
import '../../../../support/store_mocks.dart';
import '../../../../support/widget_host.dart';

/// Step 1 of the first-run setup at 1366×768 (ADR-0038), over the real use case
/// and a mocked repository.
void main() {
  late MockStoreRepository repository;
  late int timesSaved;

  setUpAll(() => registerFallbackValue(buildStore()));

  setUp(() {
    repository = MockStoreRepository();
    timesSaved = 0;
    when(
      () => repository.saveStore(any(), isFirstRun: any(named: 'isFirstRun')),
    ).thenAnswer((_) async => const Success(null));
  });

  Future<void> pumpPage(
    WidgetTester tester, {
    StoreSettings? settings,
    VoidCallback? onSwitchUser,
  }) async {
    when(repository.watchSettings)
        .thenAnswer((_) => Stream.value(settings ?? buildStoreSettings()));
    final bloc = StoreBloc(
      repository,
      SaveStoreUseCase(
        repository,
        CurrentUser(),
        StorePresence(isSetUp: false),
      ),
    )..add(const StoreEvent.started());
    addTearDown(bloc.close);
    await pumpHosted(
      tester,
      BlocProvider.value(
        value: bloc,
        child: StoreSetupPageBody(
          onSaved: () => timesSaved++,
          onSwitchUser: onSwitchUser,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextField, label);
  final next = find.widgetWithText(FilledButton, StoreStrings.next);

  testWidgets('BR-121: should save what she types and go on', (tester) async {
    // Arrange
    await pumpPage(tester);
    expect(
      find.text(AppStrings.replace(AppStrings.setupStep, {'step': '1'})),
      findsOneWidget,
    );
    expect(
      tester.getBottomLeft(next).dy,
      lessThan(storeScreen.height),
      reason: 'the button is in sight on the store screen',
    );

    // Act
    for (final (label, text) in [
      (StoreStrings.tradeNameLabel, 'Licorería Prueba'),
      (StoreStrings.rucLabel, validRuc),
      (StoreStrings.addressLabel, 'Av. Ficticia 123'),
    ]) {
      await tester.enterText(field(label), text);
    }
    // The limits come from `parameters` (BR-53).
    await tester.tap(find.text('Categoría 2 · hasta S/ 8,000.00 al mes'));
    await tester.tap(find.text('5:00 a. m.'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('6:00 a. m.').last);
    await tester.pumpAndSettle();
    await tester.tap(next);
    await tester.pumpAndSettle();

    // Assert
    verify(
      () => repository.saveStore(
        buildStore(
          phone: null,
          receiptFooter: null,
          nrusCategory: NrusCategory.category2,
          cutoffHour: 360,
        ),
        isFirstRun: true,
      ),
    ).called(1);
    expect(timesSaved, 1);
  });

  testWidgets('ADR-0039: should say what is missing under each field, the '
      'category too', (tester) async {
    // Arrange
    await pumpPage(tester);

    // Act
    await tester.enterText(field(StoreStrings.rucLabel), '10000000005');
    await tester.tap(next);
    await tester.pumpAndSettle();

    // Assert
    expect(find.text(StoreStrings.tradeNameRequired), findsOneWidget);
    expect(find.text(StoreStrings.rucInvalid), findsOneWidget);
    expect(find.text(StoreStrings.addressRequired), findsOneWidget);
    expect(find.text(StoreStrings.categoryRequired), findsOneWidget);
    expect(timesSaved, 0);
    verifyNever(
      () => repository.saveStore(any(), isFirstRun: any(named: 'isFirstRun')),
    );
  });

  testWidgets('BR-122: should take only digits in the RUC, and eleven of '
      'them', (tester) async {
    await pumpPage(tester);

    await tester.enterText(field(StoreStrings.rucLabel), '10-0000a000061');
    await tester.pump();

    expect(find.text(validRuc), findsOneWidget);
  });

  testWidgets('F10: coming back from the administrator should find what was '
      'saved', (tester) async {
    // Act
    await pumpPage(
      tester,
      settings: buildStoreSettings(
        store: buildStore(cutoffHour: 420),
        cutoffHour: 420,
      ),
    );

    // Assert
    expect(find.text('Licorería Prueba'), findsOneWidget);
    expect(find.text(validRuc), findsOneWidget);
    expect(find.text('7:00 a. m.'), findsOneWidget);
  });

  testWidgets('should stay, with what she typed, when saving '
      'fails', (tester) async {
    // Arrange
    when(
      () => repository.saveStore(any(), isFirstRun: any(named: 'isFirstRun')),
    ).thenAnswer(
      (_) async => const Error(
        AppError.persistence(
          message: 'No se pudo guardar.',
          code: '10',
          context: 'saveStore',
        ),
      ),
    );
    await pumpPage(tester, settings: buildStoreSettings(store: buildStore()));

    // Act
    await tester.enterText(field(StoreStrings.addressLabel), 'Jr. Nuevo 1');
    await tester.tap(next);
    await tester.pumpAndSettle();

    // Assert
    expect(find.text('No se pudo guardar.'), findsOneWidget);
    expect(find.text('Jr. Nuevo 1'), findsOneWidget);
    expect(timesSaved, 0);
  });

  testWidgets('BR-121: the administrator asked for it on signing in is in no '
      'step, and can let the assistant in', (tester) async {
    // Arrange
    var timesSwitched = 0;
    await pumpPage(tester, onSwitchUser: () => timesSwitched++);

    // Act
    await tester.tap(find.text(AppStrings.switchUser));

    // Assert
    expect(find.text(StoreStrings.missingSubtitle), findsOneWidget);
    expect(find.textContaining('Paso'), findsNothing);
    expect(timesSwitched, 1);
  });
}
