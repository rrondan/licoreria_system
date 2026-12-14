import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/store/store_presence.dart';
import 'package:licoreria_system/features/backup/domain/usecases/automatic_backup.dart';
import 'package:licoreria_system/features/printing/domain/usecases/print_queue_worker.dart';
import 'package:licoreria_system/main.dart';
import 'package:mocktail/mocktail.dart';

class _MockPrintQueueWorker extends Mock implements PrintQueueWorker {}

class _MockAutomaticBackup extends Mock implements AutomaticBackup {}

/// What `main()` starts, besides the window.
void main() {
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
}
