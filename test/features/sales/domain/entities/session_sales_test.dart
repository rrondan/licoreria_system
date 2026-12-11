import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_line.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_status.dart';
import 'package:licoreria_system/features/sales/domain/entities/session_sales.dart';

import '../../../../support/sales_fixtures.dart';

void main() {
  const depositLine = SaleLine(
    productName: 'Envase Pilsen 650ml',
    packagingName: 'Envase',
    packagingQuantity: 1,
    unitPrice: 50,
    appliedChilledSurcharge: 0,
    subtotal: 50,
    isReturnableLine: true,
  );

  test('BR-102: a voided sale is listed but is not revenue', () {
    // Arrange
    final sessionSales = SessionSales(
      sales: [
        buildSale(id: 'sale-3', receiptNumber: 3),
        buildSale(id: 'sale-2', receiptNumber: 2, status: SaleStatus.voided),
        buildSale(),
      ],
      expectedCash: 9200,
    );

    // Act / Assert
    expect(sessionSales.completed.map((s) => s.receiptNumber), [3, 1]);
    expect(sessionSales.completedRevenue, 3200 + 3200);
  });

  test('BR-103, decided 2026-12-11: the deposits are not revenue either', () {
    // Arrange
    final sessionSales = SessionSales(
      sales: [
        buildSale(total: 3250, lines: const [rumLine, depositLine]),
      ],
      expectedCash: 8250,
    );

    // Act / Assert
    expect(sessionSales.completedRevenue, 3200);
  });
}
