import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/backup/constants/backup_strings.dart';
import 'package:licoreria_system/features/backup/presentation/bloc/backup_bloc.dart';
import 'package:licoreria_system/features/backup/presentation/pages/backup_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/backup_fixtures.dart';
import '../../../../support/widget_host.dart';

class _MockBackupBloc extends MockBloc<BackupEvent, BackupState>
    implements BackupBloc {}

/// Respaldo, on the store PC's screen.
void main() {
  late _MockBackupBloc bloc;

  final ready = BackupState.ready(status: buildBackupStatus()) as BackupReady;

  setUpAll(() => registerFallbackValue(const BackupEvent.opened()));

  setUp(() => bloc = _MockBackupBloc());

  Future<void> pump(WidgetTester tester, BackupState state) {
    when(() => bloc.state).thenReturn(state);
    return pumpHosted(
      tester,
      BlocProvider<BackupBloc>.value(
        value: bloc,
        child: const BackupPageBody(),
      ),
    );
  }

  testWidgets('should say when each last copy was, and that the stick carries '
      'her data (BR-126)', (tester) async {
    await pump(tester, ready);

    expect(find.text('jueves 10 dic., 10:00'), findsOneWidget);
    expect(find.text(BackupStrings.never), findsOneWidget);
    expect(find.text(BackupStrings.privacy), findsOneWidget);
  });

  testWidgets('each button should do what it says', (tester) async {
    await pump(tester, ready);

    for (final (label, event) in [
      (BackupStrings.copyToUsb, const BackupEvent.usbCopyRequested()),
      (BackupStrings.copyNow, const BackupEvent.copyRequested()),
      (BackupStrings.openFolder, const BackupEvent.folderRequested()),
    ]) {
      await tester.tap(find.text(label));
      verify(() => bloc.add(event)).called(1);
    }
  });

  testWidgets('BR-124: while it copies to the stick, should say not to pull '
      'it out, and not start another', (tester) async {
    await pump(tester, ready.copyWith(running: BackupTask.toUsb));

    expect(find.text(BackupStrings.copyingToUsb), findsOneWidget);
    await tester.tap(find.text(BackupStrings.copyNow));
    await tester.tap(find.text(BackupStrings.copyToUsb));
    verifyNever(() => bloc.add(any()));
  });

  testWidgets('BR-124: with several sticks, should offer each', (tester) async {
    // Arrange
    await pump(tester, ready.copyWith(drives: const [knownStick, newStick]));

    // Act
    await tester.tap(find.text(BackupStrings.copyHere).last);

    // Assert
    expect(find.text('VENTAS (E:)'), findsOneWidget);
    verify(() => bloc.add(const BackupEvent.driveChosen(newStick))).called(1);
  });

  testWidgets('BR-125: should say what is wrong under each copy', (
    tester,
  ) async {
    await pump(
      tester,
      BackupState.ready(
        status: buildBackupStatus(failure: 'lleno', isUsbDue: true),
      ),
    );

    expect(find.text('lleno'), findsOneWidget);
    expect(find.text(BackupStrings.usbDueHelp), findsOneWidget);
  });

  testWidgets('should say a failure of hers once', (tester) async {
    await pump(
      tester,
      BackupState.ready(
        status: buildBackupStatus(failure: 'lleno'),
        errorMessage: 'lleno',
      ),
    );

    expect(find.text('lleno'), findsOneWidget);
  });

  testWidgets('should say that the copies can no longer be read, without '
      'hiding what failed on the stick', (tester) async {
    await pump(
      tester,
      BackupState.ready(
        status: buildBackupStatus(usbFailure: 'lleno'),
        isStale: true,
      ),
    );

    expect(find.text(BackupStrings.loadFailed), findsOneWidget);
    expect(find.text('lleno'), findsOneWidget);
  });

  testWidgets('should say that the copies cannot be read', (tester) async {
    await pump(tester, const BackupState.failed(BackupStrings.loadFailed));

    expect(find.text(BackupStrings.loadFailed), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('should forget what it said when she leaves', (tester) async {
    await pump(tester, ready.copyWith(notice: BackupStrings.copied));

    await setTabShown(tester, shown: false);

    verify(() => bloc.add(const BackupEvent.messageDismissed())).called(1);
  });
}
