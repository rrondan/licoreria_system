import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/reports/domain/entities/best_seller.dart';
import 'package:licoreria_system/features/reports/domain/entities/non_moving_product.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_day.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_period.dart';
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
  }) => ReportsState.ready(
    period: ReportPeriod.of(kind, day ?? today),
    today: today,
    section: section,
    report: isReading ? null : report ?? buildReport(),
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

  testWidgets('should have two sections and no export', (tester) async {
    await pump(tester, ready());

    expect(find.text('Resumen'), findsOneWidget);
    expect(find.text('Productos'), findsOneWidget);
    expect(find.text('Pagos y horas'), findsNothing);
    expect(find.text('Anuladas y salidas'), findsNothing);
    expect(find.text('Exportar CSV'), findsNothing);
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

  testWidgets('should keep the period and the section after another tab, and '
      'read today again', (tester) async {
    final repository = MockReportsRepository();
    registerFallbackValue(
      ReportPeriod.of(ReportPeriodKind.day, DateTime(2026)),
    );
    registerFallbackValue(DateTime(2026));
    var businessDay = today;
    when(repository.businessToday)
        .thenAnswer((_) async => Success(businessDay));
    when(() => repository.watchReport(any(), any()))
        .thenAnswer((_) => Stream.value(buildReport()));
    final real = ReportsBloc(
      repository,
      WatchReportUseCase(repository, signedInAdmin()),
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

    await setTabShown(tester, shown: false);
    businessDay = DateTime(2026, 12, 10);
    await setTabShown(tester, shown: true);

    expect(find.text('martes 8 dic.'), findsOneWidget);
    expect(find.text('Más vendidos'), findsOneWidget);
    expect((real.state as ReportsReady).today, DateTime(2026, 12, 10));
  });
}
