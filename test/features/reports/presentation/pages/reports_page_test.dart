import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/inventory/stock_exit_type.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/reports/domain/entities/best_seller.dart';
import 'package:licoreria_system/features/reports/domain/entities/non_moving_product.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_day.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_hour.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_period.dart';
import 'package:licoreria_system/features/reports/domain/entities/stock_exit.dart';
import 'package:licoreria_system/features/reports/domain/entities/stock_exit_totals.dart';
import 'package:licoreria_system/features/reports/domain/entities/voided_sale.dart';
import 'package:licoreria_system/features/reports/domain/usecases/export_report_usecase.dart';
import 'package:licoreria_system/features/reports/domain/usecases/watch_report_usecase.dart';
import 'package:licoreria_system/features/reports/presentation/bloc/reports_bloc.dart';
import 'package:licoreria_system/features/reports/presentation/pages/reports_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/reports_fixtures.dart';
import '../../../../support/reports_mocks.dart';
import '../../../../support/user_fixtures.dart';
import '../../../../support/widget_host.dart';

class _MockReportsBloc extends MockBloc<ReportsEvent, ReportsState>
    implements ReportsBloc {}

/// "Reportes" at the store's 1366×768.
void main() {
  late _MockReportsBloc bloc;

  final today = DateTime(2026, 12, 9);

  ReportsState ready({
    ReportPeriodKind kind = ReportPeriodKind.day,
    DateTime? day,
    ReportSection section = ReportSection.summary,
    PeriodReport? report,
    bool isReading = false,
    bool isExporting = false,
    String? exportedTo,
    String? exportError,
    String? folderError,
  }) => ReportsState.ready(
    period: ReportPeriod.of(kind, day ?? today),
    today: today,
    section: section,
    report: isReading ? null : report ?? buildReport(),
    isExporting: isExporting,
    exportedTo: exportedTo,
    exportError: exportError,
    folderError: folderError,
  );

  Future<void> pump(WidgetTester tester, ReportsState state) async {
    bloc = _MockReportsBloc();
    when(() => bloc.state).thenReturn(state);
    await pumpHosted(
      tester,
      BlocProvider<ReportsBloc>.value(
        value: bloc,
        child: const ReportsPageBody(),
      ),
    );
  }

  Finder arrow(String tooltip) => find.ancestor(
    of: find.byTooltip(tooltip),
    matching: find.byType(IconButton),
  );

  bool isEnabled(WidgetTester tester, String tooltip) =>
      tester.widget<IconButton>(arrow(tooltip)).onPressed != null;

  /// Left to right.
  List<String> inOrder(WidgetTester tester, List<String> texts) =>
      [...texts]..sort(
        (a, b) => tester
            .getTopLeft(find.text(a))
            .dx
            .compareTo(tester.getTopLeft(find.text(b)).dx),
      );

  testWidgets('should show a progress indicator while loading', (tester) async {
    await pump(tester, const ReportsState.loading());

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('should keep the selector while a period is being read', (
    tester,
  ) async {
    await pump(tester, ready(isReading: true));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Semana'), findsOneWidget);
    expect(find.text('Vendido'), findsNothing);
  });

  for (final (kind, label) in [
    (ReportPeriodKind.day, 'miércoles 9 dic.'),
    (ReportPeriodKind.week, 'Del 7 dic. al 13 dic.'),
    (ReportPeriodKind.month, 'diciembre 2026'),
  ]) {
    testWidgets('should name the ${kind.name} shown', (tester) async {
      await pump(tester, ready(kind: kind));

      expect(find.text('Reportes'), findsOneWidget);
      expect(find.text(label), findsOneWidget);
    });
  }

  testWidgets('should disable "Siguiente" on the period that holds today', (
    tester,
  ) async {
    await pump(tester, ready());

    expect(isEnabled(tester, 'Anterior'), isTrue);
    expect(isEnabled(tester, 'Siguiente'), isFalse);

    await pump(tester, ready(day: DateTime(2026, 12, 8)));

    expect(isEnabled(tester, 'Siguiente'), isTrue);
  });

  testWidgets('should ask for the period and the section she picks', (
    tester,
  ) async {
    await pump(tester, ready(day: DateTime(2026, 12, 8)));

    await tester.tap(find.text('Semana'));
    await tester.tap(find.byTooltip('Anterior'));
    await tester.tap(find.byTooltip('Siguiente'));
    await tester.tap(find.text('Productos'));

    verify(
      () =>
          bloc.add(const ReportsEvent.periodKindChosen(ReportPeriodKind.week)),
    ).called(1);
    verify(() => bloc.add(const ReportsEvent.previousPeriodRequested()))
        .called(1);
    verify(() => bloc.add(const ReportsEvent.nextPeriodRequested())).called(1);
    verify(
      () => bloc.add(const ReportsEvent.sectionChosen(ReportSection.products)),
    ).called(1);
  });

  const figures = [
    'Vendido',
    'Ventas',
    'Ganancia bruta',
    'Margen',
    'Por frío',
    'Depósitos cobrados',
  ];

  testWidgets('should show the six figures in order, at zero and "—" with no '
      'sales', (tester) async {
    await pump(tester, ready());

    expect(inOrder(tester, figures), figures);
    // Vendido, Por frío and Depósitos cobrados.
    expect(find.text('S/ 0.00'), findsNWidgets(3));
    expect(find.text('0'), findsOneWidget);
    expect(find.text('—'), findsNWidgets(2));
    expect(find.textContaining('sin costo conocido'), findsNothing);
  });

  testWidgets('should show each figure, and what sold with no cost', (
    tester,
  ) async {
    await pump(
      tester,
      ready(
        report: buildReport(
          sold: 123450,
          salesCount: 12,
          grossProfit: -500,
          marginPercent: -4,
          soldWithoutCost: 700,
          chilledRevenue: 350,
          depositsCollected: 1000,
        ),
      ),
    );

    for (final text in [
      'S/ 1,234.50',
      '12',
      '-S/ 5.00',
      '-4%',
      'S/ 3.50',
      'S/ 10.00',
      'S/ 7.00 vendidos sin costo conocido no entran en la ganancia.',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  final days = [
    ReportDay(
      day: DateTime(2026, 12, 7),
      salesCount: 2,
      sold: 5000,
      grossProfit: 1200,
    ),
    ReportDay(
      day: DateTime(2026, 12, 9),
      salesCount: 0,
      sold: 0,
      grossProfit: null,
    ),
  ];

  testWidgets('should list the days in a week or a month, not in a day', (
    tester,
  ) async {
    await pump(tester, ready(report: buildReport(days: days)));

    expect(find.text('Por día'), findsNothing);

    for (final kind in [ReportPeriodKind.week, ReportPeriodKind.month]) {
      await pump(
        tester,
        ready(
          kind: kind,
          report: buildReport(days: days),
        ),
      );

      expect(find.text('Por día'), findsOneWidget);
      expect(find.text('Día'), findsNWidgets(2)); // the pill and the column
      expect(find.text('Ganancia'), findsOneWidget);
      expect(find.text('lun 7 dic.'), findsOneWidget);
      expect(find.text('S/ 50.00'), findsOneWidget);
      expect(find.text('S/ 12.00'), findsOneWidget);
      expect(find.text('mié 9 dic.'), findsOneWidget);
    }
  });

  testWidgets('should show what sold the most and what does not move', (
    tester,
  ) async {
    await pump(
      tester,
      ready(
        section: ReportSection.products,
        report: buildReport(
          bestSellers: const [
            BestSeller(
              productId: 'p1',
              name: 'Ron Cartavio 750ml',
              units: 1200,
              sold: 3200,
              grossProfit: null,
            ),
          ],
          nonMoving: [
            NonMovingProduct(
              productId: 'p2',
              name: 'Agua Cielo 625ml',
              stock: -3,
              lastSaleDay: DateTime(2026, 11, 2),
            ),
            const NonMovingProduct(
              productId: 'p3',
              name: 'Gaseosa Kola Real 3L',
              stock: 24,
              lastSaleDay: null,
            ),
          ],
        ),
      ),
    );

    for (final text in [
      'Más vendidos',
      'Unidades',
      'Ron Cartavio 750ml',
      '1,200',
      'S/ 32.00',
      '—',
      'Sin movimiento en 30 días',
      'Stock',
      'Última venta',
      'lun 2 nov.',
      'Nunca se vendió',
      '24',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    // BR-23: negative stock stands out, as in the catalog.
    expect(
      tester.widget<Text>(find.text('-3')).style?.color,
      AppColors.onDanger,
    );
    expect(find.text('Vendido'), findsOneWidget);
    expect(find.text('Margen'), findsNothing);
  });

  testWidgets('should say when a table of products has nothing', (
    tester,
  ) async {
    await pump(tester, ready(section: ReportSection.products));

    expect(find.text('No hay ventas en este periodo.'), findsOneWidget);
    expect(find.text('No hay productos sin movimiento.'), findsOneWidget);
  });

  testWidgets('should have four sections, each with its own tables', (
    tester,
  ) async {
    const pills = [
      'Resumen',
      'Productos',
      'Pagos y horas',
      'Anuladas y salidas',
    ];
    const titles = {
      ReportSection.summary: ['Por día'],
      ReportSection.products: ['Más vendidos', 'Sin movimiento en 30 días'],
      ReportSection.paymentsAndHours: ['Por método de pago', 'Por hora'],
      ReportSection.voidsAndExits: ['Ventas anuladas', 'Salidas sin venta'],
    };

    for (final section in ReportSection.values) {
      await pump(tester, ready(kind: ReportPeriodKind.week, section: section));

      expect(inOrder(tester, pills), pills);
      for (final MapEntry(key: owner, value: tables) in titles.entries) {
        for (final title in tables) {
          expect(
            find.text(title),
            owner == section ? findsOneWidget : findsNothing,
            reason: '$title in $section',
          );
        }
      }
    }
  });

  group('"Pagos y horas"', () {
    const section = ReportSection.paymentsAndHours;

    testWidgets('should list the five methods, their total and the note, and '
        'say there is no hour, with no sales', (tester) async {
      await pump(tester, ready(section: section));

      for (final text in [
        'Método',
        'Monto',
        'Efectivo',
        'Yape',
        'Plin',
        'Tarjeta',
        'Fiado',
        'Total',
        'Incluye los depósitos cobrados.',
        'No hay ventas en este periodo.',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.text('S/ 0.00'), findsNWidgets(6));
      expect(find.text('Hora'), findsNothing);
    });

    testWidgets('should show each amount, the total and the hours in the '
        'order given', (tester) async {
      await pump(
        tester,
        ready(
          section: section,
          report: buildReport(
            payments: const {PaymentMethod.cash: 123450, PaymentMethod.tab: 50},
            hours: const [
              ReportHour(hour: 9, salesCount: 1, sold: 700),
              ReportHour(hour: 17, salesCount: 1200, sold: 2500),
              ReportHour(hour: 0, salesCount: 2, sold: 300),
            ],
          ),
        ),
      );

      for (final text in [
        'S/ 1,234.50',
        'S/ 0.50',
        'S/ 1,235.00',
        '1,200',
        'S/ 25.00',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      const hours = ['09:00', '17:00', '00:00'];
      double topOf(String hour) => tester.getTopLeft(find.text(hour)).dy;
      expect([...hours]..sort((a, b) => topOf(a).compareTo(topOf(b))), hours);
    });
  });

  group('"Anuladas y salidas"', () {
    const section = ReportSection.voidsAndExits;

    VoidedSale voided({
      int number = 1128,
      String reason = 'Se equivocó',
      String who = 'Rosa',
    }) => VoidedSale(
      id: 'sale-$number',
      receiptNumber: number,
      occurredAt: DateTime(2026, 12, 10, 0, 30),
      total: 500,
      reason: reason,
      voidedByName: who,
    );

    StockExit exit({
      StockExitType type = StockExitType.shrinkage,
      String product = 'Ron Cartavio 750ml',
      int? cost = 4800,
      String reason = 'Se rompió',
    }) => StockExit(
      id: 'exit',
      occurredAt: DateTime(2026, 12, 9, 17, 5),
      type: type,
      productName: product,
      units: 2,
      cost: cost,
      reason: reason,
    );

    testWidgets('should show a voided sale with its own date and time, its '
        'number alone, its total, why and who', (tester) async {
      await pump(
        tester,
        ready(
          section: section,
          report: buildReport(voidedSales: [voided()]),
        ),
      );

      for (final text in [
        'N.º',
        'Fecha',
        'Total',
        'Motivo',
        'Anuló',
        '1128',
        'jue 10 dic., 00:30',
        'S/ 5.00',
        'Se equivocó',
        'Rosa',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });

    testWidgets('should show the four totals at zero and say that both tables '
        'are empty', (tester) async {
      await pump(tester, ready(section: section));

      expect(
        find.text('No hay ventas anuladas en este periodo.'),
        findsOneWidget,
      );
      expect(find.text('No hay salidas en este periodo.'), findsOneWidget);
      const totals = [
        'Costo de mermas',
        'Costo de autoconsumo',
        'Costo de salidas externas',
        'Cobrado en efectivo',
      ];
      expect(inOrder(tester, totals), totals);
      expect(find.text('S/ 0.00'), findsNWidgets(4));
    });

    testWidgets('should show the totals and each exit, "Sin costo" when it is '
        'not known', (tester) async {
      await pump(
        tester,
        ready(
          section: section,
          report: buildReport(
            stockExits: [
              exit(),
              exit(type: StockExitType.ownUse, cost: null),
              exit(type: StockExitType.externalWithdrawal, cost: 960),
            ],
            exitTotals: const StockExitTotals(
              shrinkageCost: 100,
              ownUseCost: 200,
              externalWithdrawalCost: 300,
              cashReceived: 400,
            ),
          ),
        ),
      );

      for (final text in [
        'Tipo',
        'Producto',
        'Unidades',
        'Costo',
        'Merma',
        'Autoconsumo',
        'Salida externa',
        'S/ 48.00',
        'Sin costo',
        'S/ 9.60',
        'S/ 1.00',
        'S/ 2.00',
        'S/ 3.00',
        'S/ 4.00',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.text('2'), findsNWidgets(3));
      expect(find.text('mié 9 dic., 17:05'), findsNWidgets(3));
    });

    testWidgets('should keep a long reason and long names on one line, the '
        'whole reason in a tooltip', (tester) async {
      await loadAppFont(tester);
      final voidReason = 'Se equivocó de producto ' * 8 + 'y ya no';
      final exitReason = 'Se cayó del estante ' * 9 + 'anoche, tarde';
      final name = 'Cerveza de nombre largo ' * 2 + 'con más letra';
      await pump(
        tester,
        ready(
          section: section,
          report: buildReport(
            voidedSales: [
              voided(number: 999999, reason: voidReason, who: name),
            ],
            stockExits: [
              exit(
                type: StockExitType.externalWithdrawal,
                product: name,
                cost: 99999999,
                reason: exitReason,
              ),
            ],
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      for (final text in [voidReason, exitReason, name]) {
        for (final line in find.text(text).evaluate()) {
          expect(line.size!.height, lessThan(AppSpacing.xl), reason: text);
        }
      }
      for (final reason in [voidReason, exitReason]) {
        expect(find.byTooltip(reason), findsOneWidget);
      }
    });

    testWidgets('should scroll its long tables under the selector, which '
        'stays', (tester) async {
      await pump(
        tester,
        ready(
          section: section,
          report: buildReport(
            voidedSales: [for (var i = 1; i <= 60; i++) voided(number: i)],
            stockExits: [
              for (var i = 0; i < 60; i++) exit(),
              exit(product: 'El último'),
            ],
          ),
        ),
      );
      final selector = tester.getTopLeft(find.text('Semana'));
      expect(find.text('El último'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('El último'),
        600,
        scrollable: find.byType(Scrollable).last,
      );

      expect(find.text('El último'), findsOneWidget);
      expect(tester.getTopLeft(find.text('Semana')), selector);
      expect(tester.takeException(), isNull);
    });
  });

  group('"Exportar CSV"', () {
    bool isExportEnabled(WidgetTester tester) =>
        tester
            .widget<ButtonStyleButton>(
              find.ancestor(
                of: find.text('Exportar CSV'),
                matching: find.bySubtype<ButtonStyleButton>(),
              ),
            )
            .onPressed !=
        null;

    testWidgets('should be on only with the figures there and no export '
        'running', (tester) async {
      await pump(tester, const ReportsState.loading());
      expect(find.text('Exportar CSV'), findsNothing);

      await pump(tester, ready(isReading: true));
      expect(isExportEnabled(tester), isFalse);

      await pump(tester, ready(isExporting: true));
      expect(isExportEnabled(tester), isFalse);

      await pump(tester, ready());
      expect(isExportEnabled(tester), isTrue);

      await tester.tap(find.text('Exportar CSV'));
      verify(() => bloc.add(const ReportsEvent.exportRequested())).called(1);
    });

    testWidgets('should say where the files are and open that folder, a long '
        'path whole', (tester) async {
      await loadAppFont(tester);
      final folder = r'C:\Users\Demo\carpeta de nombre largo' * 8;
      await pump(
        tester,
        ready(
          section: ReportSection.voidsAndExits,
          exportedTo: folder,
          folderError: 'No se pudo abrir la carpeta.',
        ),
      );

      final notice = find.text('Se guardó en $folder.');
      expect(notice, findsOneWidget);
      expect(tester.getRect(notice).right, lessThan(storeScreen.width));
      expect(
        tester.getTopLeft(find.text('No se pudo abrir la carpeta.')).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(notice).dy),
      );
      expect(find.text('Semana'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Abrir carpeta'));
      verify(() => bloc.add(const ReportsEvent.folderRequested())).called(1);
    });

    testWidgets('should say why it failed in the place of the notice', (
      tester,
    ) async {
      await pump(tester, ready(exportError: 'No se pudo guardar a.csv.'));

      final error = tester.widget<Text>(find.text('No se pudo guardar a.csv.'));
      expect(error.style?.color, AppColors.danger);
      expect(find.textContaining('Se guardó en'), findsNothing);
      expect(find.text('Abrir carpeta'), findsNothing);
    });
  });

  testWidgets('should scroll a long table under the selector, which '
      'stays', (tester) async {
    await loadAppFont(tester);
    await pump(
      tester,
      ready(
        section: ReportSection.products,
        report: buildReport(
          bestSellers: [
            for (var i = 0; i < 60; i++)
              BestSeller(
                productId: 'p$i',
                name: 'Producto $i con un nombre muy largo ' * 6,
                units: 999999,
                sold: 99999999,
                grossProfit: -99999999,
              ),
          ],
          nonMoving: const [
            NonMovingProduct(
              productId: 'last',
              name: 'El último',
              stock: 1,
              lastSaleDay: null,
            ),
          ],
        ),
      ),
    );
    final selector = tester.getTopLeft(find.text('Semana'));
    expect(find.text('El último'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('El último'),
      600,
      scrollable: find.byType(Scrollable).last,
    );

    expect(find.text('El último'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Semana')), selector);
    expect(tester.takeException(), isNull);
  });

  testWidgets('should keep the period and the section after another tab, not '
      'the notice, and read today again', (tester) async {
    final repository = MockReportsRepository();
    registerFallbackValue(
      ReportPeriod.of(ReportPeriodKind.day, DateTime(2026)),
    );
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(buildReport());
    when(
      () => repository.exportReport(
        period: any(named: 'period'),
        today: any(named: 'today'),
        report: any(named: 'report'),
      ),
    ).thenAnswer((_) async => const Success(r'C:\reports'));
    var businessDay = today;
    when(repository.businessToday)
        .thenAnswer((_) async => Success(businessDay));
    when(() => repository.watchReport(any(), any()))
        .thenAnswer((_) => Stream.value(buildReport()));
    final real = ReportsBloc(
      repository,
      WatchReportUseCase(repository, signedInAdmin()),
      ExportReportUseCase(repository, signedInAdmin()),
    )..add(const ReportsEvent.started());
    addTearDown(real.close);
    await pumpHosted(
      tester,
      BlocProvider<ReportsBloc>.value(
        value: real,
        child: const ReportsPageBody(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Anterior'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Productos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exportar CSV'));
    await tester.pumpAndSettle();
    expect(find.text(r'Se guardó en C:\reports.'), findsOneWidget);

    await setTabShown(tester, shown: false);
    businessDay = DateTime(2026, 12, 10);
    await setTabShown(tester, shown: true);

    expect(find.text('martes 8 dic.'), findsOneWidget);
    expect(find.text('Más vendidos'), findsOneWidget);
    expect(find.textContaining('Se guardó en'), findsNothing);
    expect((real.state as ReportsReady).today, DateTime(2026, 12, 10));
  });
}
