import 'package:injectable/injectable.dart';

/// The wall clock, behind a class so a rule that depends on the time of day
/// can be tested at any hour.
///
/// BR-76 is the first such rule in a datasource: whether the open session
/// belongs to an earlier business day (ADR-0030) depends on *now*. A test that
/// read `DateTime.now()` would pass or fail with the hour it runs at.
@lazySingleton
class Clock {
  const Clock();

  DateTime now() => DateTime.now();
}
