import 'package:licoreria_system/core/utils/clock.dart';

/// 2026-12-10 10:00 local — a business-day morning, well past the 05:00 cutoff.
final DateTime tenAm = DateTime(2026, 12, 10, 10);

/// A clock the test sets by hand, so a rule or a timestamp can be checked at
/// any hour (BR-76, D11). One for every test, rather than a copy per file
/// (PR #9 review, S5).
class FakeClock implements Clock {
  FakeClock([DateTime? current]) : current = current ?? tenAm;

  DateTime current;

  @override
  DateTime now() => current;
}
