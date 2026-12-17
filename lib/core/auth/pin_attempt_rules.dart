import 'dart:math';

import 'package:licoreria_system/core/constants/app_strings.dart';

/// BR-117: how long a user waits after wrong PINs. Decided by the shopkeeper on
/// 2026-12-09, from the PR #5 review.
///
/// Pure, so the rule is tested on its own and the datasource only stores what it
/// says. In `core/` because the wait is the same whether the PIN was typed to
/// sign in or to authorize a purchase (BR-115).
abstract final class PinAttemptRules {
  /// Wrong PINs in a row that are free; the next one starts the wait.
  static const int freeAttempts = 5;

  static const Duration firstWait = Duration(seconds: 30);

  /// The wait doubles up to here and stays. A wait, never a lock-out: after it,
  /// the next PIN is checked as usual.
  static const Duration longestWait = Duration(minutes: 15);

  /// The wait after [failures] wrong PINs in a row. [Duration.zero] while still
  /// within the free attempts.
  static Duration waitAfter(int failures) {
    if (failures < freeAttempts) return Duration.zero;
    final doublings = min(failures - freeAttempts, 20);
    final wait = firstWait * pow(2, doublings).toInt();
    return wait > longestWait ? longestWait : wait;
  }

  /// "30 s", "2 min" — rounded up, so she never comes back a second early.
  static String describe(Duration remaining) {
    final seconds = (remaining.inMilliseconds / 1000).ceil();
    if (seconds < 120) {
      return AppStrings.replace(AppStrings.waitSeconds, {
        'seconds': '$seconds',
      });
    }
    return AppStrings.replace(AppStrings.waitMinutes, {
      'minutes': '${(seconds / 60).ceil()}',
    });
  }
}
