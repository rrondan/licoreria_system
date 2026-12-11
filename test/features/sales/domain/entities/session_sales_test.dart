import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_status.dart';
import 'package:licoreria_system/features/sales/domain/entities/session_sales.dart';

import '../../../../support/sales_fixtures.dart';

void main() {
  test('BR-102: a voided sale is listed but is not revenue', () {
    // Arrange
    final sessionSales = SessionSales(
      sales: [
        buildSale(id: 'sale-3', receiptNumber: 3, total: 1000),
        buildSale(
          id: 'sale-2',
          receiptNumber: 2,
          total: 5000,
          status: SaleStatus.voided,
        ),
        buildSale(),
      ],
      expectedCash: 9200,
    );

    // Act / Assert
    expect(sessionSales.completed.map((s) => s.receiptNumber), [3, 1]);
    expect(sessionSales.completedTotal, 1000 + 3200);
  });
}
