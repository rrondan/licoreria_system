import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/reports/domain/usecases/gross_profit_rules.dart';

/// Gross profit and margin over the lines that have a cost (BR-61).
void main() {
  /// A tally of one line that sold [subtotal] and cost [cost].
  ProfitTally of(int subtotal, int cost) =>
      ProfitTally()..add(subtotal: subtotal, unitCost: cost, units: 1);

  test('should round the margin to a whole percent, half away from zero', () {
    // 1 of 200 is 0.5 %, 3 of 200 is 1.5 %.
    expect(of(200, 199).marginPercent, 1);
    expect(of(200, 197).marginPercent, 2);
    expect(of(200, 201).marginPercent, -1);
    expect(of(200, 203).marginPercent, -2);
    expect(of(1000, 996).marginPercent, 0);
    expect(of(3, 1).marginPercent, 67);
  });

  test('should leave the lines with no cost out, and count what they sold', () {
    final tally = ProfitTally()
      ..add(subtotal: 1000, unitCost: 300, units: 2)
      ..add(subtotal: 500, unitCost: 0, units: 1);

    expect(tally.grossProfit, 400);
    expect(tally.marginPercent, 40);
    expect(tally.soldWithoutCost, 500);
  });

  test('should have neither profit nor margin with no line with a cost', () {
    expect(ProfitTally().grossProfit, isNull);
    expect(ProfitTally().marginPercent, isNull);
    expect(of(500, 0).grossProfit, isNull);
    expect(of(500, 0).marginPercent, isNull);
  });

  test('should have no margin when the lines with a cost add up to zero', () {
    expect(of(0, 100).grossProfit, -100);
    expect(of(0, 100).marginPercent, isNull);
  });
}
