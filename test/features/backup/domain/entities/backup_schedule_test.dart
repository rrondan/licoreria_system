import 'package:flutter_test/flutter_test.dart';

import '../../../../support/backup_fixtures.dart';
import '../../../../support/fake_clock.dart';

/// When a copy is due — BR-123. The cutoff is 05:00.
void main() {
  test('BR-123: is due when nothing was copied yet', () {
    expect(buildSchedule().isDueAt(tenAm), isTrue);
  });

  test('BR-123: is never due with an empty database', () {
    expect(buildSchedule(hasData: false).isDueAt(tenAm), isFalse);
  });

  test('BR-123, ADR-0030: is due once per business day, which starts at the '
      'cutoff and not at midnight', () {
    final schedule = buildSchedule(lastCopyAt: DateTime(2026, 12, 10, 5));

    expect(schedule.isDueAt(tenAm), isFalse);
    expect(schedule.isDueAt(DateTime(2026, 12, 11, 0, 30)), isFalse);
    expect(schedule.isDueAt(DateTime(2026, 12, 11, 4, 59)), isFalse);
    expect(schedule.isDueAt(DateTime(2026, 12, 11, 5)), isTrue);
  });

  test('BR-123: is due when a session closed after the last copy', () {
    final copiedAt = DateTime(2026, 12, 10, 22);
    final now = DateTime(2026, 12, 10, 22, 1);

    expect(
      buildSchedule(
        lastCopyAt: copiedAt,
        lastCloseAt: copiedAt.add(const Duration(seconds: 1)),
      ).isDueAt(now),
      isTrue,
    );
    // A file's date has no milliseconds: the same second is that close's.
    expect(
      buildSchedule(lastCopyAt: copiedAt, lastCloseAt: copiedAt).isDueAt(now),
      isFalse,
    );
  });

  test('BR-123: a copy dated in the future does not stop the next ones', () {
    expect(buildSchedule(lastCopyAt: DateTime(2031)).isDueAt(tenAm), isTrue);
  });
}
