import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/newer_database_exception.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/core/logging/app_logger.dart';
import 'package:licoreria_system/core/startup/startup_failure_app.dart';
import 'package:licoreria_system/core/store/store_presence.dart';
import 'package:licoreria_system/features/backup/domain/usecases/automatic_backup.dart';
import 'package:licoreria_system/features/license/domain/usecases/license_watch.dart';
import 'package:licoreria_system/features/printing/domain/usecases/print_queue_worker.dart';
import 'package:licoreria_system/main.dart';
import 'package:mocktail/mocktail.dart';

import 'support/documents_folder.dart';

class _MockPrintQueueWorker extends Mock implements PrintQueueWorker {}

class _MockAutomaticBackup extends Mock implements AutomaticBackup {}

class _MockLicenseWatch extends Mock implements LicenseWatch {}

/// What `main()` starts, besides the window.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ADR-0027, BR-123, BR-128: the app starts draining the print queue, '
      'watching for the backup and checking the license', () async {
    // Arrange
    final worker = _MockPrintQueueWorker();
    when(worker.start).thenAnswer((_) async {});
    final backup = _MockAutomaticBackup();
    when(backup.start).thenAnswer((_) async {});
    final license = _MockLicenseWatch();
    when(license.start).thenAnswer((_) async {});
    final container = GetIt.asNewInstance()
      ..registerSingleton<PrintQueueWorker>(worker)
      ..registerSingleton<AutomaticBackup>(backup)
      ..registerSingleton<LicenseWatch>(license)
      ..registerSingleton(CurrentUser())
      ..registerSingleton(StorePresence(isSetUp: true));

    // Act
    await startApp(container);

    // Assert
    verify(worker.start).called(1);
    verify(backup.start).called(1);
    verify(license.start).called(1);
  });

  test('ADR-0020 rule 4: a database that cannot open shows the failure and '
      'leaves its reason in the log', () async {
    // Arrange
    final documents = useTemporaryDocuments();
    addTearDown(() async {
      await getIt<AppDatabase>().close();
      await getIt.reset();
    });
    File('${documents.path}/LicoreriaSystem/licoreria.sqlite')
      ..createSync(recursive: true)
      ..writeAsStringSync('not a database ' * 100);

    // Act
    final app = await launch();

    // Assert
    expect(app, isA<StartupFailureApp>());
    await getIt<AppLogger>().pendingWrites;
    final log = File('${documents.path}/LicoreriaSystem/logs/app.log');
    expect(log.readAsStringSync(), contains('file is not a database'));
  });

  test('ADR-0025: a database that a newer version changed shows the window '
      'that says the app is older than its data', () async {
    // Arrange
    final documents = useTemporaryDocuments();
    addTearDown(() async {
      // The refusal comes before the database is opened, so there may be none.
      if (getIt.isRegistered<AppDatabase>()) {
        await getIt<AppDatabase>().close();
      }
      await getIt.reset();
    });
    final file = File('${documents.path}/LicoreriaSystem/licoreria.sqlite')
      ..parent.createSync(recursive: true);
    final newer = AppDatabase(NativeDatabase(file));
    await newer.customStatement(
      'PRAGMA user_version = ${AppDatabase.latestSchemaVersion + 1}',
    );
    await newer.close();

    // Act
    final app = await launch();
    // The failure is still being written: on Windows the temporary folder
    // cannot be deleted while the log is open.
    await getIt<AppLogger>().pendingWrites;

    // Assert
    // The window picks its message by the type of the error: another one would
    // tell her to call for help instead of to install the newer version.
    expect(
      app,
      isA<StartupFailureApp>().having(
        (app) => app.error,
        'error',
        isA<NewerDatabaseException>(),
      ),
    );
    // installer/test.ps1 looks for these words to tell a failed start from a
    // good one, since both open a window: change them in both places.
    final log = File('${documents.path}/LicoreriaSystem/logs/app.log');
    expect(log.readAsStringSync(), contains('Uncaught error'));
  });
}
