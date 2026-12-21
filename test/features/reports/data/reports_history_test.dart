import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/features/reports/data/datasources/reports_local_data_source.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_figures.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_period.dart';

import '../../../support/fake_clock.dart';
import '../../../support/history_fixtures.dart';
import '../../../support/test_database.dart';

/// The reports of BR-101 over the seeded history, seeded on Monday 21 December
/// 2026 at noon.
///
/// **The expected values were worked out apart from the reports**: by SQL
/// aggregates over the seeded rows, the business day taken as the date five
/// hours earlier, and written here as literals. The history is the same on
/// every run, so a change to it or to a report shows up here.
void main() {
  final now = DateTime(2026, 12, 21, 12);
  final today = DateTime(2026, 12, 21);

  late AppDatabase database;
  late ReportsLocalDataSource dataSource;

  setUpAll(() async {
    database = openTestDatabase();
    await seedHistory(database, now);
    dataSource = ReportsLocalDataSource(database, FakeClock(now));
  });

  tearDownAll(() => database.close());

  Future<PeriodReport> read(ReportPeriodKind kind, DateTime day) =>
      dataSource.watchReport(ReportPeriod.of(kind, day), today).first;

  Future<PeriodReport> aDay() =>
      read(ReportPeriodKind.day, DateTime(2026, 12, 18));
  Future<PeriodReport> lastWeek() =>
      read(ReportPeriodKind.week, DateTime(2026, 12, 14));
  Future<PeriodReport> lastMonth() =>
      read(ReportPeriodKind.month, DateTime(2026, 11));

  test('the figures of a day: sold, gross profit and margin, chilled revenue '
      'and deposits', () async {
    expect(
      (await aDay()).figures,
      const ReportFigures(
        sold: 14900,
        salesCount: 4,
        grossProfit: 3382,
        marginPercent: 23,
        soldWithoutCost: 0,
        chilledRevenue: 800,
        depositsCollected: 4000,
      ),
    );
  });

  test('the figures of the week before', () async {
    expect(
      (await lastWeek()).figures,
      const ReportFigures(
        sold: 93300,
        salesCount: 29,
        grossProfit: 23604,
        marginPercent: 25,
        soldWithoutCost: 0,
        chilledRevenue: 3750,
        depositsCollected: 9200,
      ),
    );
  });

  test('the figures of the month before, with what sold before its first '
      'purchase', () async {
    expect(
      (await lastMonth()).figures,
      const ReportFigures(
        sold: 401550,
        salesCount: 109,
        grossProfit: 98830,
        marginPercent: 28,
        soldWithoutCost: 48500,
        chilledRevenue: 11600,
        depositsCollected: 30400,
      ),
    );
  });

  test('each day of the week before', () async {
    expect(
      [
        for (final d in (await lastWeek()).days)
          (d.day.day, d.salesCount, d.sold, d.grossProfit),
      ],
      [
        (14, 5, 8600, 1984),
        (15, 4, 23000, 5108),
        (16, 4, 2350, 828),
        (17, 4, 17600, 5620),
        (18, 4, 14900, 3382),
        (19, 4, 4450, 1196),
        (20, 4, 22400, 5486),
      ],
    );
  });

  test('each day of the month before, the ones before the history at '
      'zero', () async {
    final days = (await lastMonth()).days;

    expect(days, hasLength(30));
    expect(
      [for (final d in days.take(8)) (d.salesCount, d.sold, d.grossProfit)],
      [
        (0, 0, null),
        (0, 0, null),
        (0, 0, null),
        (0, 0, null),
        (0, 0, null),
        (5, 11850, null),
        (5, 15900, null),
        (5, 10000, 2760),
      ],
    );
    expect(
      (days[18].salesCount, days[18].sold, days[18].grossProfit),
      (4, 74500, 21460),
    );
    expect(days.fold(0, (sum, d) => sum + d.sold), 401550);
  });

  test('what sold the most in a day, the week and the month before', () async {
    Future<List<(String, int, int, int?)>> ranked(
      Future<PeriodReport> report,
    ) async => [
      for (final s in (await report).bestSellers)
        (s.name, s.units, s.sold, s.grossProfit),
    ];

    expect((await ranked(aDay())).take(3), [
      ('Agua Cielo 625ml', 45, 5400, 990),
      ('Cerveza Pilsen 650ml retornable', 16, 6900, 1940),
      ('Gaseosa Inca Kola 500ml', 12, 2600, 452),
    ]);
    expect(await ranked(lastWeek()), [
      ('Gaseosa Inca Kola 500ml', 100, 21800, 3900),
      ('Agua Cielo 625ml', 97, 11900, 2394),
      ('Cerveza Pilsen 650ml retornable', 43, 19200, 5870),
      ('Cerveza Pilsen 355ml lata', 40, 14800, 4800),
      ('Cerveza Cusqueña 620ml retornable', 15, 7000, 1300),
      ('Ron Cartavio 750ml', 6, 16800, 4800),
      ('Gaseosa Kola Real 3L', 3, 1800, 540),
    ]);
    expect(await ranked(lastMonth()), [
      ('Gaseosa Inca Kola 500ml', 299, 65550, 12240),
      ('Agua Cielo 625ml', 250, 31150, 6950),
      ('Cerveza Pilsen 355ml lata', 144, 53400, 16250),
      ('Cerveza Pilsen 650ml retornable', 133, 57600, 16290),
      ('Cerveza Cusqueña 620ml retornable', 69, 33500, 6100),
      ('Ron Cartavio 750ml', 50, 140000, 36800),
      ('Gaseosa Kola Real 3L', 24, 14400, 3420),
      ('Gaseosa Guaraná 1.5L', 13, 5950, 780),
    ]);
  });

  test('what has not sold in the last 30 business days', () async {
    expect(
      [
        for (final p in (await aDay()).nonMoving)
          (p.name, p.stock, p.lastSaleDay),
      ],
      [
        ('Gaseosa Guaraná 1.5L', 43, DateTime(2026, 11, 15)),
        ('Cerveza Pilsen 305ml', 0, null),
      ],
    );
  });
}
