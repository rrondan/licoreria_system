import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/stocktake_rules.dart';

void main() {
  int? total(List<PackCount> packs, {int? looseUnits}) =>
      StocktakeRules.countedUnits(packs: packs, looseUnits: looseUnits);

  test(
    'BR-01: packs are multiplied by their factor, and loose units added',
    () {
      expect(total([(factor: 20, count: 20)], looseUnits: 7), 407);
      expect(
        total([(factor: 20, count: 2), (factor: 6, count: 3)], looseUnits: 4),
        62,
      );
    },
  );

  test('BR-65: an empty field counts as 0 when another has a number', () {
    expect(total([(factor: 20, count: null)], looseUnits: 7), 7);
    expect(total([(factor: 20, count: null), (factor: 6, count: 3)]), 18);
  });

  test('BR-65: with every field empty there is no total', () {
    expect(total([(factor: 20, count: null), (factor: 6, count: null)]), null);
  });

  test('BR-65: a single 0 is a count of 0', () {
    expect(total([(factor: 20, count: 0)]), 0);
    expect(total([(factor: 20, count: null)], looseUnits: 0), 0);
  });

  test('BR-65: a total over the limit is not cut', () {
    expect(
      total([(factor: 999999, count: 999999)], looseUnits: 999999),
      999999000000,
    );
  });
}
