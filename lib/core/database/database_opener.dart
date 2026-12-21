import 'package:drift/native.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/database_backup.dart';
import 'package:licoreria_system/core/database/database_location.dart';
import 'package:licoreria_system/core/database/newer_database_exception.dart';
import 'package:licoreria_system/core/database/seeds/demo_seed.dart';
import 'package:licoreria_system/core/database/seeds/history_seed.dart';
import 'package:licoreria_system/core/utils/clock.dart';

/// Brings the database up, in the order the guarantees require.
///
/// 1. Resolve `Documents\LicoreriaSystem\` and create it if missing (ADR-0031).
/// 2. **Refuse a file that a newer version already changed** ([NewerDatabaseException]):
///    opening it is enough to damage it. It happens after going back to an older
///    installer, or restoring a newer copy.
/// 3. **Copy the file if a migration is pending** (ADR-0025). This happens before
///    the open, because `beforeOpen` runs *after* `onUpgrade` and would be too late
///    — see `DatabaseBackup` for the whole argument.
/// 4. Open. `onCreate` builds v1 and seeds the regulatory parameters; `onUpgrade`
///    runs whatever steps apply; `beforeOpen` turns foreign keys on.
/// 5. Load the demo data if `--dart-define=SEED=demo` was passed, and after it
///    the trading history if `SEED=history` was.
///
/// The seed flag is read with `String.fromEnvironment`, which is resolved at **build
/// time**. A release build compiled without it cannot be talked into seeding at
/// runtime, which is what `03-test-data.md` means by "seeds never run in a release
/// build without the explicit flag".
Future<AppDatabase> openAppDatabase({
  bool seedDemoData = _seedRequested,
  bool seedHistory = _historyRequested,
  Clock clock = const Clock(),
}) async {
  final file = await DatabaseLocation.resolveFile();
  final backups = await DatabaseLocation.resolveBackupsDirectory();

  final fileVersion = DatabaseBackup.readSchemaVersion(file);
  if (fileVersion != null && fileVersion > AppDatabase.latestSchemaVersion) {
    throw NewerDatabaseException(
      fileVersion: fileVersion,
      appVersion: AppDatabase.latestSchemaVersion,
    );
  }

  await DatabaseBackup(
    databaseFile: file,
    backupsDirectory: backups,
  ).backupIfMigrationPending(
    targetSchemaVersion: AppDatabase.latestSchemaVersion,
  );

  final database = AppDatabase(NativeDatabase.createInBackground(file));

  if (seedHistory) {
    // Dated before the history, so that the opening stock comes first.
    await DemoSeed.apply(database, at: HistorySeed.openingDate(clock.now()));
    await HistorySeed.apply(database, clock: clock);
  } else if (seedDemoData) {
    await DemoSeed.apply(database);
  }

  return database;
}

/// Whether this build was compiled with `--dart-define=SEED=demo` or
/// `SEED=history`.
const bool _seedRequested = DemoSeed.isDemoBuild;

/// Whether it was compiled with `--dart-define=SEED=history`.
const bool _historyRequested =
    String.fromEnvironment('SEED') == DemoSeed.historyFlagValue;
