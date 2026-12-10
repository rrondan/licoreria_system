import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/utils/clock.dart';

import '../../support/test_database.dart';

class _FixedClock implements Clock {
  const _FixedClock(this.current);

  final DateTime current;

  @override
  DateTime now() => current;
}

/// `OutboxWriter` — the one place a `sync_outbox` row is written (D11).
void main() {
  final tenAm = DateTime(2026, 12, 10, 10);
  late AppDatabase db;
  late OutboxWriter outbox;

  setUp(() {
    db = openTestDatabase();
    outbox = OutboxWriter(db, _FixedClock(tenAm));
  });

  tearDown(() => db.close());

  Future<void> writeOne() => outbox.write(
    entity: 'users',
    entityId: 'user-1',
    operation: 'insert',
    payload: {'id': 'user-1', 'name': 'Rosa', 'deletedAt': null},
  );

  test(
    'should write the row, with the payload as JSON and the clock time',
    () async {
      // Act
      await writeOne();

      // Assert
      final row = await db.select(db.syncOutboxTable).getSingle();
      expect(row.entity, 'users');
      expect(row.entityId, 'user-1');
      expect(row.operation, 'insert');
      expect(jsonDecode(row.payload), {
        'id': 'user-1',
        'name': 'Rosa',
        'deletedAt': null,
      });
      expect(row.createdAt, tenAm.millisecondsSinceEpoch);
    },
  );

  test(
    'ADR-0029: should roll back with the transaction it was written in',
    () async {
      // Act — the business write fails after its outbox row was written.
      final failing = db.transaction(() async {
        await writeOne();
        throw StateError('the business write failed');
      });

      // Assert
      await expectLater(failing, throwsStateError);
      expect(await db.select(db.syncOutboxTable).get(), isEmpty);
    },
  );
}
