import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/utils/day_label.dart';

void main() {
  test('long reads as the shopkeeper says it', () {
    expect(DayLabel.long(DateTime(2026, 12, 9)), 'miércoles 9 dic.');
    expect(DayLabel.long(DateTime(2026, 9, 14)), 'lunes 14 set.');
  });

  test('short drops the weekday', () {
    expect(DayLabel.short(DateTime(2026, 12, 7)), '7 dic.');
  });

  test('numeric puts the day first, as the receipt does', () {
    expect(DayLabel.numeric(DateTime(2026, 12, 3)), '03/12/2026');
  });

  test('weekdayShortWithTime adds the time of the clock, in 24 hours', () {
    expect(
      DayLabel.weekdayShortWithTime(DateTime(2026, 12, 9, 17, 5)),
      'mié 9 dic., 17:05',
    );
    expect(
      DayLabel.weekdayShortWithTime(DateTime(2026, 12, 10, 0, 30)),
      'jue 10 dic., 00:30',
    );
  });

  test('weekdayShort shortens the weekday, for a column of days', () {
    expect(DayLabel.weekdayShort(DateTime(2026, 12, 9)), 'mié 9 dic.');
  });
}
