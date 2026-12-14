import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/core/logging/app_logger.dart';
import 'package:licoreria_system/core/startup/startup_failure_app.dart';
import 'package:licoreria_system/core/store/store_presence.dart';
import 'package:licoreria_system/features/backup/domain/usecases/automatic_backup.dart';
import 'package:licoreria_system/features/printing/domain/usecases/print_queue_worker.dart';
import 'package:licoreria_system/main.dart';
import 'package:mocktail/mocktail.dart';

import 'support/documents_folder.dart';

class _MockPrintQueueWorker extends Mock implements PrintQueueWorker {}

class _MockAutomaticBackup extends Mock implements AutomaticBackup {}

/// What `main()` starts, besides the window.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ADR-0027, BR-123: the app starts draining the print queue and '
      'watching for the backup', () async {
    // Arrange
    final worker = _MockPrintQueueWorker();
    when(worker.start).thenAnswer((_) async {});
    final backup = _MockAutomaticBackup();
    when(backup.start).thenAnswer((_) async {});
    final container = GetIt.asNewInstance()
      ..registerSingleton<PrintQueueWorker>(worker)
      ..registerSingleton<AutomaticBackup>(backup)
      ..registerSingleton(CurrentUser())
      ..registerSingleton(StorePresence(isSetUp: true));

    // Act
    await startApp(container);

    // Assert
    verify(worker.start).called(1);
    verify(backup.start).called(1);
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
}
