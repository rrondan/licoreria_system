import 'dart:io';

import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/seeds/regulatory_parameters.dart';
import 'package:licoreria_system/core/store/store_presence.dart';

/// Empties the business tables and leaves a database ready for handover —
/// `docs/domain/03-test-data.md`.
///
/// This is the step **before** the store starts using the system: develop and demo
/// with the seeds, reset, and the shopkeeper begins clean. With `store` emptied, the
/// next launch runs the first-run wizard.
///
/// The order below is not cosmetic. Four things happen and each one is load-bearing:
///
/// 1. **A copy is taken first**, to `backups/pre-reset-{timestamp}.sqlite`. This is
///    the only operation in the app that deliberately destroys data, so it is also
///    the one that most needs an undo.
/// 2. **The rows are deleted, the tables are not dropped.** The document says "drops
///    all business tables"; dropping them would leave a database whose schema no
///    longer matches `schemaVersion`, and the next launch would find v1 recorded and
///    no tables to match — a state no migration step describes.
/// 3. **`parameters` is preserved.** The NRUS thresholds are the tax regime's data,
///    not the store's, and they survive precisely because they were never business
///    data (BR-53).
/// 4. **Deletion runs child-first.** Foreign keys are enforced, so deleting
///    `products` before `sale_lines` would be rejected. The order below is the
///    dependency graph read backwards.
class FactoryReset {
  const FactoryReset(this.database, this.currentUser, this.storePresence);

  final AppDatabase database;

  /// Signed out after the reset: every user was just deleted, and a session
  /// left open would stamp the next write with an id that no longer exists
  /// (PR #5 review S3).
  final CurrentUser currentUser;

  /// Cleared with the store, so the router opens the setup on its first step.
  final StorePresence storePresence;

  /// Copies the database, empties the business tables and re-seeds the regulatory
  /// parameters. Returns the backup written, or `null` when there was no file to
  /// copy — an in-memory database in a test, for instance.
  ///
  /// The caller is responsible for the typed confirmation the settings screen
  /// requires. This class does not ask; it does.
  Future<File?> run({File? databaseFile, Directory? backupsDirectory}) async {
    final backup = await _backup(databaseFile, backupsDirectory);

    await database.transaction(() async {
      // Children before parents. Every one of these is a business table.
      await database.delete(database.saleLinesTable).go();
      await database.delete(database.salePaymentsTable).go();
      await database.delete(database.cashMovementsTable).go();
      await database.delete(database.tabMovementsTable).go();
      await database.delete(database.salesTable).go();
      await database.delete(database.cashSessionsTable).go();
      await database.delete(database.purchaseLinesTable).go();
      await database.delete(database.purchasesTable).go();
      await database.delete(database.stockMovementsTable).go();
      await database.delete(database.packagingReturnablesTable).go();
      await database.delete(database.packagingsTable).go();
      await database.delete(database.productsTable).go();
      await database.delete(database.categoriesTable).go();
      await database.delete(database.customersTable).go();
      await database.delete(database.suppliersTable).go();
      // After everything that names a user: sales, cash, purchases and products
      // all point at `users`. The demo users go too — the shopkeeper creates her
      // own administrator on the next launch.
      await database.delete(database.usersTable).go();

      // Local and ephemeral: a queued receipt for a sale that no longer exists is
      // worse than no receipt, and an outbox entry for a deleted row would be
      // pushed to a cloud that has no idea.
      await database.delete(database.printQueueTable).go();
      await database.delete(database.syncOutboxTable).go();

      // Emptied last, so that if anything above fails the store details are still
      // there and the wizard does not run against half a database.
      await database.delete(database.storeTable).go();
    });

    // Nobody is left to be signed in as, and there is no store. The router sees
    // the sign-out and goes to the first-run setup, so the store goes first.
    storePresence.isSetUp = false;
    currentUser.signOut();

    // Defensive rather than necessary: `parameters` is never deleted above. It
    // costs one idempotent statement and it means a reset can never leave the NRUS
    // alarm without its thresholds.
    await RegulatoryParameters.apply(
      database,
      now: DateTime.now().toUtc().millisecondsSinceEpoch,
    );

    return backup;
  }

  Future<File?> _backup(File? databaseFile, Directory? backupsDirectory) async {
    if (databaseFile == null ||
        backupsDirectory == null ||
        !databaseFile.existsSync()) {
      return null;
    }

    if (!backupsDirectory.existsSync()) {
      backupsDirectory.createSync(recursive: true);
    }

    final timestamp = DateTime.now()
        .toUtc()
        .toIso8601String()
        .replaceAll(':', '-')
        .replaceAll('.', '-');
    final destination = File(
      '${backupsDirectory.path}${Platform.pathSeparator}'
      'pre-reset-$timestamp.sqlite',
    );
    databaseFile.copySync(destination.path);
    return destination;
  }
}
