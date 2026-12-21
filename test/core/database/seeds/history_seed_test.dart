import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/seeds/demo_seed.dart';
import 'package:licoreria_system/core/database/seeds/history_seed.dart';
import 'package:licoreria_system/core/utils/business_day.dart';

import '../../../support/fake_clock.dart';
import '../../../support/history_fixtures.dart';
import '../../../support/test_database.dart';

/// The seeded history of `03-test-data.md`, behind `SEED=history`.
void main() {
  final now = DateTime(2026, 12, 21, 12);
  final today = DateTime(2026, 12, 21);

  Future<List<Map<String, Object?>>> rowsOf(AppDatabase db, String sql) async =>
      [for (final row in await db.customSelect(sql).get()) row.data];

  group('the history', () {
    late AppDatabase db;
    late bool seeded;

    setUpAll(() async {
      db = openTestDatabase();
      seeded = await seedHistory(db, now);
    });

    tearDownAll(() => db.close());

    Future<int> count(String sql) async =>
        (await rowsOf(db, 'SELECT COUNT(*) AS n FROM ($sql)')).single['n']!
            as int;

    DateTime at(Object? ms) => DateTime.fromMillisecondsSinceEpoch(ms! as int);

    test('should hold 200 sales over the 45 business days before the seeding '
        'day', () async {
      expect(seeded, isTrue);
      final sales = await rowsOf(db, 'SELECT occurred_at FROM sales');
      final days = {
        for (final sale in sales)
          BusinessDay.of(sale['occurred_at']! as int, cutoffMinutes: 300),
      };

      expect(sales, hasLength(200));
      expect(days, {
        for (var back = 1; back <= 45; back++)
          DateTime(today.year, today.month, today.day - back),
      });
    });

    test('should hold 45 closed sessions, most even, three short and two '
        'over, and today\'s open with no sales', () async {
      expect(
        await count(
          "SELECT 1 FROM cash_sessions WHERE status = 'closed' "
          'AND variance = 0',
        ),
        40,
      );
      expect(await count('SELECT 1 FROM cash_sessions WHERE variance < 0'), 3);
      expect(await count('SELECT 1 FROM cash_sessions WHERE variance > 0'), 2);
      final open = await rowsOf(
        db,
        "SELECT id, opened_at FROM cash_sessions WHERE status = 'open'",
      );
      expect(open, hasLength(1));
      expect(
        BusinessDay.of(open.single['opened_at']! as int, cutoffMinutes: 300),
        today,
      );
      expect(
        await count(
          'SELECT 1 FROM sales WHERE cash_session_id = '
          "(SELECT id FROM cash_sessions WHERE status = 'open')",
        ),
        0,
      );
    });

    test('should hold each case of the test data at least as often as it '
        'asks', () async {
      final sales = await rowsOf(db, 'SELECT occurred_at FROM sales');
      final pastMidnight = sales.where((sale) {
        final time = at(sale['occurred_at']);
        return time.hour == 0 || (time.hour == 1 && time.minute <= 30);
      });
      expect(pastMidnight.length, greaterThanOrEqualTo(15));

      const returnable =
          'SELECT sale_id FROM sale_lines WHERE is_returnable_line = 0 '
          "AND product_name LIKE '%retornable'";
      const deposits =
          'SELECT sale_id FROM sale_lines WHERE is_returnable_line = 1';
      // Empties that came in with a sale.
      const empties =
          "SELECT reference_id FROM stock_movements WHERE type = 'sale' "
          'AND base_quantity > 0';

      for (final (label, sql, least) in [
        (
          'chilled',
          'SELECT DISTINCT sale_id FROM sale_lines WHERE is_chilled = 1',
          60,
        ),
        (
          'a crate with full deposits',
          'SELECT DISTINCT sale_id FROM sale_lines '
              "WHERE packaging_name = 'Jaba x12' "
              'AND sale_id IN ($deposits) AND sale_id NOT IN ($empties)',
          10,
        ),
        (
          'a full exchange',
          'SELECT DISTINCT sale_id FROM ($returnable) '
              'WHERE sale_id NOT IN ($deposits)',
          10,
        ),
        (
          'a partial exchange',
          'SELECT id FROM sales WHERE id IN ($deposits) AND id IN ($empties)',
          5,
        ),
        (
          'a mixed payment',
          'SELECT sale_id FROM sale_payments GROUP BY sale_id '
              'HAVING COUNT(*) > 1',
          15,
        ),
        ('a tab', "SELECT sale_id FROM sale_payments WHERE method = 'tab'", 8),
        ('voided', "SELECT id FROM sales WHERE status = 'voided'", 5),
        (
          'a Boleta',
          "SELECT id FROM sales WHERE issued_document = 'boleta' "
              'AND document_series IS NOT NULL',
          12,
        ),
        (
          'over S/ 700 with its DNI',
          'SELECT id FROM sales WHERE total > 70000 '
              'AND customer_id_number IS NOT NULL',
          2,
        ),
      ]) {
        expect(await count(sql), greaterThanOrEqualTo(least), reason: label);
      }
    });

    test('should hold the exits and the purchases of the test data', () async {
      Future<int> movements(String type) =>
          count("SELECT 1 FROM stock_movements WHERE type = '$type'");

      expect(await movements('own_use'), 4);
      expect(await movements('external_withdrawal'), 2);
      expect(await movements('shrinkage'), 3);
      expect(
        await count(
          'SELECT 1 FROM cash_movements '
          "WHERE type = 'external_withdrawal'",
        ),
        1,
      );
      expect(await count('SELECT 1 FROM purchases'), 6);
      expect(
        await count(
          'SELECT product_id FROM purchase_lines GROUP BY product_id '
          'HAVING COUNT(DISTINCT base_unit_cost) > 1',
        ),
        greaterThanOrEqualTo(1),
      );
    });

    test('should sell some products before their first purchase, with no '
        'cost, and most after', () async {
      final noCost = await count(
        'SELECT 1 FROM sale_lines WHERE is_returnable_line = 0 '
        'AND base_unit_cost = 0',
      );
      final costed = await count(
        'SELECT 1 FROM sale_lines WHERE is_returnable_line = 0 '
        'AND base_unit_cost > 0',
      );

      expect(noCost, greaterThan(0));
      expect(costed, greaterThan(noCost * 4));
    });

    test('should leave a product last sold before the last 30 days, and one '
        'never sold', () async {
      final recent = DateTime(2026, 11, 22, 5).millisecondsSinceEpoch;
      final last = await rowsOf(db, '''
        SELECT p.name, MAX(s.occurred_at) AS last FROM products p
        LEFT JOIN sale_lines l ON l.product_id = p.id
        LEFT JOIN sales s ON s.id = l.sale_id AND s.status = 'completed'
        WHERE p.is_active = 1 AND p.is_returnable = 0 GROUP BY p.id
      ''');
      final idle = {
        for (final row in last)
          if ((row['last'] as int? ?? 0) < recent)
            row['name']: row['last'] != null,
      };

      expect(idle, {
        'Gaseosa Guaraná 1.5L': true,
        'Cerveza Pilsen 305ml': false,
      });
    });

    test('should leave no receipt waiting to print', () async {
      expect(await count('SELECT 1 FROM print_queue'), 0);
    });

    test('should date the opening stock before the first sale', () async {
      final opening = await rowsOf(
        db,
        'SELECT MAX(occurred_at) AS at FROM stock_movements '
        "WHERE type = 'opening_stock'",
      );
      final first = await rowsOf(
        db,
        'SELECT MIN(occurred_at) AS at FROM sales',
      );

      expect(
        opening.single['at']! as int,
        lessThan(first.single['at']! as int),
      );
    });

    test('should satisfy all 26 invariants', () async {
      for (final MapEntry(key: invariant, value: violations)
          in invariantViolations.entries) {
        expect(await rowsOf(db, violations), isEmpty, reason: invariant);
      }
    });

    test('should seed nothing over the history itself', () async {
      expect(await HistorySeed.apply(db, clock: FakeClock(now)), isFalse);
      expect(await count('SELECT 1 FROM sales'), 200);
    });
  });

  test('should give the same rows on two runs at the same moment, ids '
      'aside', () async {
    Future<Map<String, List<String>>> run() async {
      final db = openTestDatabase();
      await seedHistory(db, now);
      final tables = <String, List<String>>{};
      for (final table in [
        'sales',
        'sale_lines',
        'sale_payments',
        'cash_sessions',
        'cash_movements',
        'stock_movements',
        'purchases',
        'purchase_lines',
        'tab_movements',
        'products',
        'customers',
      ]) {
        tables[table] = [
          for (final row in await rowsOf(db, 'SELECT * FROM $table'))
            [
              for (final MapEntry(:key, :value) in row.entries)
                if (key != 'id' && !key.endsWith('_id')) '$key=$value',
            ].join(' '),
        ]..sort();
      }
      await db.close();
      return tables;
    }

    expect(await run(), await run());
  });

  for (final (name, clock) in [
    ('at 00:30', DateTime(2026, 12, 21, 0, 30)),
    ('before the store opens', DateTime(2026, 12, 21, 5, 10)),
  ]) {
    test('should date nothing after the clock\'s now, run $name', () async {
      final db = openTestDatabase();
      addTearDown(db.close);

      await seedHistory(db, clock);

      for (final (table, column) in [
        ('sales', 'occurred_at'),
        ('cash_sessions', 'opened_at'),
        ('cash_sessions', 'closed_at'),
        ('stock_movements', 'occurred_at'),
      ]) {
        final latest = await rowsOf(
          db,
          'SELECT MAX($column) AS at FROM $table',
        );
        expect(
          latest.single['at']! as int,
          lessThanOrEqualTo(clock.millisecondsSinceEpoch),
          reason: '$table.$column',
        );
      }
    });
  }

  group('should seed nothing', () {
    late AppDatabase db;

    setUp(() async {
      db = openTestDatabase();
      await DemoSeed.apply(db, at: HistorySeed.openingDate(now));
    });

    tearDown(() => db.close());

    Future<void> expectNothing() async {
      expect(await HistorySeed.apply(db, clock: FakeClock(now)), isFalse);
      expect(await db.select(db.salesTable).get(), isEmpty);
      expect(await db.select(db.purchasesTable).get(), isEmpty);
    }

    test('over a database with a cash session', () async {
      await db.customStatement(
        'INSERT INTO cash_sessions (id, created_at, updated_at, opened_at, '
        "opening_float, status, opened_by_user_id) SELECT 'open', 1, 1, 1, 0, "
        "'open', id FROM users LIMIT 1",
      );

      await expectNothing();
    });

    test('into a store that is not the demo one', () async {
      await db.customStatement("UPDATE store SET trade_name = 'Otra'");

      await expectNothing();
    });

    test('into a demo store whose catalog changed', () async {
      await db.customStatement(
        "UPDATE products SET name = 'Otro' WHERE name = 'Ron Cartavio 750ml'",
      );

      await expectNothing();
    });
  });
}
