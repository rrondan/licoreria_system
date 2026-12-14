import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';

import '../../support/test_database.dart';

/// The SQLite mapping, tested directly.
///
/// ADR-0009 singles this out as **the most fragile part of the data layer** — it
/// depends on numeric result codes — and notes that the reference project's
/// equivalent base class was the one piece of infrastructure that *did* have its own
/// test. This is the standard being replicated.
class _TestDataSource extends BaseLocalDataSource {
  const _TestDataSource(super.database);
}

void main() {
  late AppDatabase database;
  late _TestDataSource dataSource;

  setUp(() {
    database = openTestDatabase();
    dataSource = _TestDataSource(database);
  });

  tearDown(() => database.close());

  group('mapSqliteException', () {
    AppError map(int extendedResultCode) =>
        BaseLocalDataSource.mapSqliteException(
          SqliteException(
            message: 'irrelevant',
            extendedResultCode: extendedResultCode,
          ),
          context: 'probe',
        );

    test('should classify a UNIQUE violation as a duplicate', () {
      // Arrange & Act
      final error = map(2067);

      // Assert
      // The schema produces this on purpose: four of its indexes are partial and
      // unique, so a duplicate is the most likely constraint the shopkeeper meets.
      expect(error, isA<PersistenceError>());
      expect(error.message, AppStrings.persistenceDuplicate);
      expect(error.code, '2067');
      expect(error.context, 'probe');
    });

    test('should classify a PRIMARY KEY violation as a duplicate too', () {
      // Arrange & Act & Assert
      // Different code, same sentence: the shopkeeper cannot act differently on
      // the two, and inventing a second message would only add vocabulary.
      expect(map(1555).message, AppStrings.persistenceDuplicate);
      expect(map(2579).message, AppStrings.persistenceDuplicate);
    });

    test('should classify a FOREIGN KEY violation as a missing reference', () {
      // Arrange & Act
      final error = map(787);

      // Assert
      expect(error.message, AppStrings.persistenceMissingReference);
    });

    test('should classify CHECK and NOT NULL violations as a broken rule', () {
      // Arrange & Act & Assert
      // Eight of the twenty-three invariants are row CHECKs, so this is the code
      // an invariant produces when it fires.
      expect(map(275).message, AppStrings.persistenceRuleViolated);
      expect(map(1299).message, AppStrings.persistenceRuleViolated);
    });

    test('should classify an unrecognised constraint code by its primary code', () {
      // Arrange & Act
      // 19 is SQLITE_CONSTRAINT. An extended code we have not enumerated still
      // has to land in the constraint family rather than in the catch-all.
      final error = map(3091);

      // Assert
      expect(error.message, AppStrings.persistenceRuleViolated);
    });

    test(
      'should classify a full disk as the one failure she can fix herself',
      () {
        // Arrange & Act
        final error = map(13);

        // Assert
        expect(error.message, AppStrings.persistenceDiskFull);
      },
    );

    test('should classify busy and locked as transient', () {
      // Arrange & Act & Assert
      // Retrying is the right advice here and nowhere else, which is why these
      // two are not folded into the generic message.
      expect(map(5).message, AppStrings.persistenceBusy);
      expect(map(6).message, AppStrings.persistenceBusy);
      expect(map(261).message, AppStrings.persistenceBusy);
    });

    test('should classify corruption as stop-using-the-system', () {
      // Arrange & Act & Assert
      // The only message that tells her to stop, because continuing writes over
      // the evidence and the backups are what is left.
      expect(map(11).message, AppStrings.persistenceCorrupted);
      expect(map(26).message, AppStrings.persistenceCorrupted);
    });

    test('should fall back explicitly for an unknown code', () {
      // Arrange & Act
      final error = map(1);

      // Assert
      // An explicit fallback, still inside `persistence`: the failure did come
      // from SQLite, and calling it `unknown` would lose that.
      expect(error, isA<PersistenceError>());
      expect(error.message, AppStrings.persistenceUnexpected);
    });
  });

  group('guard', () {
    test('should return the value when the operation succeeds', () async {
      // Arrange & Act
      final result = await dataSource.guard(() async => 42);

      // Assert
      expect(result, 42);
    });

    test(
      'should translate a real constraint violation from a real insert',
      () async {
        // Arrange
        await database
            .into(database.categoriesTable)
            .insert(_category.toInsertable());

        // Act
        Future<void> insertDuplicate() => dataSource.guard(
          () => database
              .into(database.categoriesTable)
              .insert(_category.toInsertable()),
          context: 'insertCategory',
        );

        // Assert
        // Not a synthesised exception: an actual duplicate primary key going through
        // an actual insert, which is what makes the code mapping above worth
        // trusting.
        await expectLater(
          insertDuplicate,
          throwsA(
            isA<PersistenceError>().having(
              (e) => e.message,
              'message',
              AppStrings.persistenceDuplicate,
            ),
          ),
        );
      },
    );

    test(
      'should not reclassify an AppError that is already classified',
      () async {
        // Arrange
        const original = AppError.business(
          message: 'sin sesión abierta',
          code: 'BR-20',
          context: null,
        );

        // Act
        Future<void> failing() =>
            dataSource.guard(() async => throw original, context: 'nested');

        // Assert
        // A nested guard, or a subclass raising a domain rule, must arrive intact.
        // Reclassifying is exactly the loss of information ADR-0004 rejects.
        await expectLater(failing, throwsA(same(original)));
      },
    );

    test(
      'should classify the same when the database runs in the background, as '
      'it does in the app',
      () async {
        // Arrange — drift wraps what comes from its isolate, and the in-memory
        // database of the other tests has none.
        final directory = Directory.systemTemp.createTempSync('licoreria');
        addTearDown(() => directory.deleteSync(recursive: true));
        final background = AppDatabase(
          NativeDatabase.createInBackground(
            File('${directory.path}/db.sqlite'),
          ),
        );
        addTearDown(background.close);
        await background
            .into(background.categoriesTable)
            .insert(_category.toInsertable());

        // Act & Assert
        await expectLater(
          _TestDataSource(background).guard(
            () => background
                .into(background.categoriesTable)
                .insert(_category.toInsertable()),
          ),
          throwsA(
            isA<PersistenceError>().having(
              (e) => e.message,
              'message',
              AppStrings.persistenceDuplicate,
            ),
          ),
        );
      },
    );

    test('should wrap a non-database failure as unknown', () async {
      // Arrange & Act
      Future<void> failing() => dataSource.guard(
        () async => throw StateError('a bug'),
        context: 'buggy',
      );

      // Assert
      // A bug still has to arrive somewhere legible rather than escape as an
      // unhandled async failure.
      await expectLater(
        failing,
        throwsA(
          isA<UnknownError>()
              .having((e) => e.message, 'message', AppStrings.unknownFailure)
              // The operation label and the stack trace both survive. The trace is
              // captured now because ADR-0020's logger is not built yet, and a
              // trace that was never captured cannot be recovered when it is.
              .having((e) => e.context, 'context', contains('buggy'))
              .having((e) => e.context, 'context', contains('#0')),
        ),
      );
    });

    test('should carry the stack trace on a database failure too', () async {
      // Arrange
      await database
          .into(database.categoriesTable)
          .insert(_category.toInsertable());

      // Act
      Future<void> insertDuplicate() => dataSource.guard(
        () => database
            .into(database.categoriesTable)
            .insert(_category.toInsertable()),
        context: 'insertCategory',
      );

      // Assert
      // The classified path keeps the message intact — that is what reaches the
      // screen — while the trace rides along in `context`, which never does.
      await expectLater(
        insertDuplicate,
        throwsA(
          isA<PersistenceError>()
              .having(
                (e) => e.message,
                'message',
                AppStrings.persistenceDuplicate,
              )
              .having((e) => e.context, 'context', contains('insertCategory'))
              .having((e) => e.context, 'context', contains('#0')),
        ),
      );
    });
  });

  group('transaction', () {
    test('should commit every write when the block succeeds', () async {
      // Arrange & Act
      await dataSource.transaction(() async {
        await database
            .into(database.categoriesTable)
            .insert(_category.toInsertable());
        await database
            .into(database.categoriesTable)
            .insert(_otherCategory.toInsertable());
      });

      // Assert
      expect(
        await database.select(database.categoriesTable).get(),
        hasLength(2),
      );
    });

    test('should roll back every write when the block fails partway', () async {
      // Arrange & Act
      Future<void> failingTransaction() => dataSource.transaction(() async {
        await database
            .into(database.categoriesTable)
            .insert(_category.toInsertable());
        throw StateError('halfway');
      });

      // Assert
      // This is the guarantee that stops a sale from ending up half-recorded, and
      // it lives in infrastructure rather than in every use case's discipline.
      await expectLater(failingTransaction, throwsA(isA<UnknownError>()));
      expect(await database.select(database.categoriesTable).get(), isEmpty);
    });

    test(
      'should roll back and translate when a constraint fires mid-block',
      () async {
        // Arrange
        await database
            .into(database.categoriesTable)
            .insert(_category.toInsertable());

        // Act
        Future<void> failingTransaction() => dataSource.transaction(() async {
          await database
              .into(database.categoriesTable)
              .insert(_otherCategory.toInsertable());
          await database
              .into(database.categoriesTable)
              .insert(_category.toInsertable());
        }, context: 'twoInserts');

        // Assert
        await expectLater(failingTransaction, throwsA(isA<PersistenceError>()));
        // The first insert inside the transaction is gone; the pre-existing row
        // stays. Rollback and translation both happened.
        final rows = await database.select(database.categoriesTable).get();
        expect(rows.map((c) => c.id), ['cat-1']);
      },
    );
  });
}

const Category _category = Category(
  id: 'cat-1',
  name: 'Cerveza',
  sortOrder: 0,
  createdAt: 1,
  updatedAt: 1,
  deletedAt: null,
);

const Category _otherCategory = Category(
  id: 'cat-2',
  name: 'Gaseosa',
  sortOrder: 1,
  createdAt: 1,
  updatedAt: 1,
  deletedAt: null,
);
