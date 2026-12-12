/// Shared database doubles — ADR-0017, rule 5.
///
/// The reference project had **45 test files declaring their own mocks** and no
/// shared library at all. `test/support/` exists so that starting a new test costs a
/// few lines, because the probability a test gets written is a function of how much
/// it costs to start one.
library;

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:licoreria_system/core/database/app_database.dart';

/// An in-memory database with the real schema, real constraints and real indexes.
///
/// Not a fake: it is `AppDatabase` over `NativeDatabase.memory()`, so a `CHECK` that
/// is wrong in the schema is wrong here too. That matters more than speed — eight of
/// the twenty-three invariants are row `CHECK`s and four are partial unique indexes,
/// and testing those against a mock would test the mock.
AppDatabase openTestDatabase() => AppDatabase(
  NativeDatabase.memory(
    setup: (database) {
      // NativeDatabase.memory() opens a fresh connection per test, and SQLite
      // disables foreign keys on every one of them. The production database turns
      // them on in `beforeOpen`; this keeps the test honest about the same thing.
      database.execute('PRAGMA foreign_keys = ON;');
    },
  ),
);

/// The DDL SQLite actually stored for [name], as it appears in `sqlite_master`.
///
/// Used to assert that a declared invariant reached the database rather than the
/// documentation. drift assembles `CREATE TABLE` at runtime from the column
/// definitions, so reading it back from SQLite is the only way to see what was
/// really created.
Future<String> schemaSqlFor(AppDatabase database, String name) async {
  final rows = await database
      .customSelect(
        'SELECT sql FROM sqlite_master WHERE name = ?',
        variables: [Variable<String>(name)],
      )
      .get();
  if (rows.isEmpty) return '';
  return rows.first.read<String?>('sql') ?? '';
}

/// Every object SQLite holds of the given `type` — `table`, `index`, and so on.
Future<Set<String>> schemaObjectNames(AppDatabase database, String type) async {
  final rows = await database
      .customSelect(
        'SELECT name FROM sqlite_master WHERE type = ?',
        variables: [Variable<String>(type)],
      )
      .get();
  return rows.map((row) => row.read<String>('name')).toSet();
}
