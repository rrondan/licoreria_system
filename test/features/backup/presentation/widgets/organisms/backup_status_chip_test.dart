import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/widgets/bar_alert_chip.dart';
import 'package:licoreria_system/features/backup/constants/backup_strings.dart';
import 'package:licoreria_system/features/backup/presentation/bloc/backup_bloc.dart';
import 'package:licoreria_system/features/backup/presentation/widgets/widgets.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../support/backup_fixtures.dart';
import '../../../../../support/widget_host.dart';

class _MockBackupBloc extends MockBloc<BackupEvent, BackupState>
    implements BackupBloc {}

/// The copies on the dark bar — BR-125.
void main() {
  late _MockBackupBloc bloc;

  setUp(() => bloc = _MockBackupBloc());

  Future<void> pump(
    WidgetTester tester,
    BackupState state, {
    VoidCallback? onOpen,
  }) {
    when(() => bloc.state).thenReturn(state);
    return pumpHosted(
      tester,
      BlocProvider<BackupBloc>.value(
        value: bloc,
        child: Center(child: BackupStatusChip(onOpen: onOpen)),
      ),
    );
  }

  testWidgets('BR-125: should show nothing while all is well', (tester) async {
    await pump(tester, BackupState.ready(status: buildBackupStatus()));

    expect(find.byType(BarAlertChip), findsNothing);
  });

  for (final (what, state, label) in [
    (
      'a failed copy first',
      BackupState.ready(
        status: buildBackupStatus(
          failure: 'x',
          usbFailure: 'x',
          isUsbDue: true,
        ),
      ),
      BackupStrings.barFailed,
    ),
    (
      'then one that did not reach the stick',
      BackupState.ready(
        status: buildBackupStatus(usbFailure: 'x', isUsbDue: true),
      ),
      BackupStrings.barUsbFailed,
    ),
    (
      'then the week without one',
      BackupState.ready(status: buildBackupStatus(isUsbDue: true)),
      BackupStrings.barUsbDue,
    ),
    (
      'that the copies cannot be read',
      const BackupState.failed(BackupStrings.loadFailed),
      BackupStrings.barFailed,
    ),
    (
      'that the copies can no longer be read',
      BackupState.ready(status: buildBackupStatus(), isStale: true),
      BackupStrings.barFailed,
    ),
  ]) {
    testWidgets('BR-125: should say $what', (tester) async {
      await pump(tester, state);

      expect(
        find.descendant(
          of: find.byType(BarAlertChip),
          matching: find.byType(Text),
        ),
        findsOneWidget,
      );
      expect(find.text(label), findsOneWidget);
    });
  }

  testWidgets('BR-126: should open the screen for the administrator, and only '
      'tell the assistant', (tester) async {
    // Arrange
    var opened = 0;
    final due = BackupState.ready(status: buildBackupStatus(isUsbDue: true));
    await pump(tester, due, onOpen: () => opened++);

    // Act
    await tester.tap(find.text(BackupStrings.barUsbDue));

    // Assert
    expect(opened, 1);
    await pump(tester, due);
    await tester.tap(find.text(BackupStrings.barUsbDue));
    expect(opened, 1);
  });
}
