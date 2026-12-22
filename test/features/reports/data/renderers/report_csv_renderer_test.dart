import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/inventory/stock_exit_type.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/features/reports/data/renderers/report_csv_renderer.dart';
import 'package:licoreria_system/features/reports/domain/entities/best_seller.dart';
import 'package:licoreria_system/features/reports/domain/entities/non_moving_product.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_day.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_hour.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_period.dart';
import 'package:licoreria_system/features/reports/domain/entities/stock_exit.dart';
import 'package:licoreria_system/features/reports/domain/entities/stock_exit_totals.dart';
import 'package:licoreria_system/features/reports/domain/entities/voided_sale.dart';

import '../../../../support/reports_fixtures.dart';

/// The files of the reports, as a spreadsheet in Spanish (Peru) opens them.
void main() {
  final today = DateTime(2026, 12, 9);

  List<ReportFile> render(
    PeriodReport report, {
    ReportPeriodKind kind = ReportPeriodKind.week,
  }) => ReportCsvRenderer.render(
    period: ReportPeriod.of(kind, today),
    today: today,
    report: report,
  );

  /// The file of [table], without its byte-order mark, line by line.
  List<String> linesOf(PeriodReport report, String table) {
    final file = render(report)
        .singleWhere((file) => file.name.startsWith('${table}_2026'));
    return file.content.substring(1).split('\r\n');
  }

  VoidedSale voided(String reason, {String who = 'Rosa'}) => VoidedSale(
    id: 'sale',
    receiptNumber: 1128,
    occurredAt: DateTime(2026, 12, 9, 0, 30),
    total: 123450,
    reason: reason,
    voidedByName: who,
  );

  for (final (kind, days) in [
    (ReportPeriodKind.day, '2026-12-09_2026-12-09'),
    (ReportPeriodKind.week, '2026-12-07_2026-12-13'),
    (ReportPeriodKind.month, '2026-12-01_2026-12-31'),
  ]) {
    test('should name the nine files of a ${kind.name}, in the order of the '
        'screen, with its days even if it has not ended', () {
      expect(render(buildReport(), kind: kind).map((file) => file.name), [
        'resumen_$days.csv',
        'por-dia_$days.csv',
        'productos_$days.csv',
        'sin-movimiento_2026-12-09.csv',
        'pagos_$days.csv',
        'horas_$days.csv',
        'anuladas_$days.csv',
        'salidas_$days.csv',
        'salidas-totales_$days.csv',
      ]);
    });
  }

  test('should write each table with its columns, no symbol and no '
      'grouping', () {
    final report = buildReport(
      sold: 123450,
      salesCount: 1200,
      grossProfit: -1250,
      marginPercent: -4,
      soldWithoutCost: 700,
      chilledRevenue: 350,
      depositsCollected: 1000,
      days: [
        ReportDay(
          day: DateTime(2026, 12, 7),
          salesCount: 1200,
          sold: 123450,
          grossProfit: -1250,
        ),
        ReportDay(
          day: DateTime(2026, 12, 8),
          salesCount: 0,
          sold: 0,
          grossProfit: null,
        ),
      ],
      bestSellers: const [
        BestSeller(
          productId: 'p1',
          name: 'Cerveza Cusqueña 620ml',
          units: 1200,
          sold: 123450,
          grossProfit: null,
        ),
      ],
      nonMoving: [
        NonMovingProduct(
          productId: 'p2',
          name: 'Gaseosa Guaraná 1.5L',
          stock: -3,
          lastSaleDay: DateTime(2026, 11, 2),
        ),
        const NonMovingProduct(
          productId: 'p3',
          name: 'Ron',
          stock: 1200,
          lastSaleDay: null,
        ),
      ],
      payments: const {PaymentMethod.cash: 123450, PaymentMethod.tab: 1000},
      hours: const [
        ReportHour(hour: 9, salesCount: 1200, sold: 123450),
        ReportHour(hour: 0, salesCount: 1, sold: 0),
      ],
      voidedSales: [voided('Se equivocó')],
      stockExits: [
        StockExit(
          id: 'e1',
          occurredAt: DateTime(2026, 12, 9, 17, 5),
          type: StockExitType.externalWithdrawal,
          productName: 'Ron',
          units: 1200,
          cost: 123450,
          reason: 'Pedido fuera',
        ),
        StockExit(
          id: 'e2',
          occurredAt: DateTime(2026, 12, 8, 9),
          type: StockExitType.ownUse,
          productName: 'Agua',
          units: 1,
          cost: null,
          reason: 'Casa',
        ),
      ],
      exitTotals: const StockExitTotals(
        shrinkageCost: 0,
        ownUseCost: 5,
        externalWithdrawalCost: 123450,
        cashReceived: 2000,
      ),
    );

    expect(
      [for (final file in render(report)) file.content],
      [
        '\uFEFFVendido;Ventas;Ganancia bruta;Margen;Por frío;'
            'Depósitos cobrados;Vendido sin costo\r\n'
            '1234.50;1200;-12.50;-4;3.50;10.00;7.00\r\n',
        '\uFEFFDía;Ventas;Vendido;Ganancia\r\n'
            '2026-12-07;1200;1234.50;-12.50\r\n'
            '2026-12-08;0;0.00;\r\n',
        '\uFEFFProducto;Unidades;Vendido;Ganancia\r\n'
            'Cerveza Cusqueña 620ml;1200;1234.50;\r\n',
        '\uFEFFProducto;Stock;Última venta\r\n'
            'Gaseosa Guaraná 1.5L;-3;2026-11-02\r\n'
            'Ron;1200;Nunca se vendió\r\n',
        '\uFEFFMétodo;Monto\r\n'
            'Efectivo;1234.50\r\n'
            'Yape;0.00\r\n'
            'Plin;0.00\r\n'
            'Tarjeta;0.00\r\n'
            'Fiado;10.00\r\n'
            'Total;1244.50\r\n',
        '\uFEFFHora;Ventas;Vendido\r\n'
            '09:00;1200;1234.50\r\n'
            '00:00;1;0.00\r\n',
        '\uFEFFN.º;Fecha;Total;Motivo;Anuló\r\n'
            '1128;2026-12-09 00:30;1234.50;Se equivocó;Rosa\r\n',
        '\uFEFFFecha;Tipo;Producto;Unidades;Costo;Motivo\r\n'
            '2026-12-09 17:05;Salida externa;Ron;1200;1234.50;Pedido fuera\r\n'
            '2026-12-08 09:00;Autoconsumo;Agua;1;;Casa\r\n',
        '\uFEFFCosto de mermas;Costo de autoconsumo;'
            'Costo de salidas externas;Cobrado en efectivo\r\n'
            '0.00;0.05;1234.50;20.00\r\n',
      ],
    );
  });

  test('should keep the header of a table with no rows, and the rows that are '
      'always there', () {
    final report = buildReport();

    expect(linesOf(report, 'resumen')[1], '0.00;0;;;0.00;0.00;0.00');
    expect(linesOf(report, 'salidas-totales')[1], '0.00;0.00;0.00;0.00');
    // The header, the five methods, the total and what follows the last CRLF.
    expect(linesOf(report, 'pagos'), hasLength(8));
    for (final table in [
      'por-dia',
      'productos',
      'sin-movimiento',
      'horas',
      'anuladas',
      'salidas',
    ]) {
      expect(linesOf(report, table), [isNotEmpty, isEmpty], reason: table);
    }
  });

  test('should quote what would break a row', () {
    final report = buildReport(
      voidedSales: [
        voided('uno; dos'),
        voided('dijo "no"'),
        voided('una\nlínea', who: 'otra\rmás'),
      ],
    );

    expect(render(report)[6].content.split('\r\n').skip(1), [
      '1128;2026-12-09 00:30;1234.50;"uno; dos";Rosa',
      '1128;2026-12-09 00:30;1234.50;"dijo ""no""";Rosa',
      '1128;2026-12-09 00:30;1234.50;"una\nlínea";"otra\rmás"',
      '',
    ]);
  });

  test('should keep a spreadsheet from running a text as a formula', () {
    final report = buildReport(
      bestSellers: const [
        BestSeller(
          productId: 'p',
          name: '+Agua',
          units: 1,
          sold: 100,
          grossProfit: -1250,
        ),
      ],
      voidedSales: [
        voided('=1+1'),
        voided('-uno', who: '@Rosa'),
        voided('=A1;"x"'),
        voided('a = b'),
      ],
    );

    expect(linesOf(report, 'productos')[1], "'+Agua;1;1.00;-12.50");
    expect(
      [
        for (final line in linesOf(report, 'anuladas').skip(1).take(4))
          line.substring('1128;2026-12-09 00:30;1234.50;'.length),
      ],
      ["'=1+1;Rosa", "'-uno;'@Rosa", '"\'=A1;""x""";Rosa', 'a = b;Rosa'],
    );
  });

  test('should write a reason of 200 characters whole', () {
    final reason = 'x' * 200;

    expect(
      linesOf(buildReport(voidedSales: [voided(reason)]), 'anuladas')[1],
      '1128;2026-12-09 00:30;1234.50;$reason;Rosa',
    );
  });
}
