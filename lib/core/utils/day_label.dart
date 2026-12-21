import 'package:intl/intl.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';

/// A day as the shopkeeper says it: "miércoles 9 dic.", or "9 dic." where
/// room is short. Shared by every screen that names a business day
/// (ADR-0030), so the sale's banner and the bar's cash chip agree.
abstract final class DayLabel {
  static final DateFormat _numeric = DateFormat('dd/MM/yyyy');

  static String long(DateTime day) => AppStrings.replace(AppStrings.dayFormat, {
    'weekday': AppStrings.weekdays[day.weekday - 1],
    'day': '${day.day}',
    'month': AppStrings.monthsShort[day.month - 1],
  });

  /// "mié 9 dic.", for a column of days.
  static String weekdayShort(DateTime day) =>
      AppStrings.replace(AppStrings.dayFormat, {
        'weekday': AppStrings.weekdaysShort[day.weekday - 1],
        'day': '${day.day}',
        'month': AppStrings.monthsShort[day.month - 1],
      });

  static String short(DateTime day) => AppStrings.replace(
    AppStrings.shortDayFormat,
    {'day': '${day.day}', 'month': AppStrings.monthsShort[day.month - 1]},
  );

  /// "09/12/2026", the day first as the receipt prints it. `DateFormat.yMd()`
  /// puts the month first: the app sets no locale.
  static String numeric(DateTime day) => _numeric.format(day);
}
