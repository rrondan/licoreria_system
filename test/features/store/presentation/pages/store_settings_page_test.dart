import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/store/store_presence.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/store/constants/store_strings.dart';
import 'package:licoreria_system/features/store/domain/usecases/save_store_usecase.dart';
import 'package:licoreria_system/features/store/presentation/bloc/store_bloc.dart';
import 'package:licoreria_system/features/store/presentation/pages/store_settings_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/store_fixtures.dart';
import '../../../../support/store_mocks.dart';
import '../../../../support/user_fixtures.dart';
import '../../../../support/widget_host.dart';

/// "Datos de la tienda" at 1366×768 (ADR-0038).
void main() {
  testWidgets('BR-121, BR-11: should correct the data and say so, with the '
      'cutoff locked after the first session', (tester) async {
    // Arrange
    final repository = MockStoreRepository();
    final corrected = buildStore(address: 'Jr. Nuevo 1', cutoffHour: 360);
    when(repository.watchSettings).thenAnswer(
      (_) => Stream.value(
        buildStoreSettings(
          store: buildStore(cutoffHour: 360),
          cutoffHour: 360,
          canChangeCutoff: false,
        ),
      ),
    );
    when(() => repository.saveStore(corrected, isFirstRun: false))
        .thenAnswer((_) async => const Success(null));
    final bloc = StoreBloc(
      repository,
      SaveStoreUseCase(
        repository,
        signedInAdmin(),
        StorePresence(isSetUp: true),
      ),
    )..add(const StoreEvent.started());
    addTearDown(bloc.close);
    await pumpHosted(
      tester,
      BlocProvider.value(value: bloc, child: const StoreSettingsPageBody()),
    );
    await tester.pumpAndSettle();

    // Act — the locked hour does not open.
    await tester.tap(find.text('6:00 a. m.'));
    await tester.pumpAndSettle();
    expect(find.text('7:00 a. m.'), findsNothing);
    expect(find.text(StoreStrings.cutoffLocked), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, StoreStrings.addressLabel),
      'Jr. Nuevo 1',
    );
    await tester.tap(find.widgetWithText(FilledButton, StoreStrings.save));
    await tester.pumpAndSettle();

    // Assert
    expect(find.text(StoreStrings.saved), findsOneWidget);
    verify(() => repository.saveStore(corrected, isFirstRun: false)).called(1);

    // Act — she corrects something else: that is not saved yet.
    await tester.enterText(
      find.widgetWithText(TextField, StoreStrings.phoneLabel),
      '988888888',
    );
    await tester.pumpAndSettle();
    expect(find.text(StoreStrings.saved), findsNothing);
  });

  testWidgets('should not say it saved to whoever comes back from another '
      'tab', (tester) async {
    // Arrange
    final repository = MockStoreRepository();
    when(
      repository.watchSettings,
    ).thenAnswer((_) => Stream.value(buildStoreSettings(store: buildStore())));
    when(() => repository.saveStore(buildStore(), isFirstRun: false))
        .thenAnswer((_) async => const Success(null));
    final bloc = StoreBloc(
      repository,
      SaveStoreUseCase(
        repository,
        signedInAdmin(),
        StorePresence(isSetUp: true),
      ),
    )..add(const StoreEvent.started());
    addTearDown(bloc.close);
    await pumpHosted(
      tester,
      BlocProvider.value(value: bloc, child: const StoreSettingsPageBody()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, StoreStrings.save));
    await tester.pumpAndSettle();
    expect(find.text(StoreStrings.saved), findsOneWidget);

    // Act
    await setTabShown(tester, shown: false);
    await setTabShown(tester, shown: true);

    // Assert
    expect(find.text(StoreStrings.saved), findsNothing);
  });
}
