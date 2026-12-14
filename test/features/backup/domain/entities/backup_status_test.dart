import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/backup/domain/entities/backup_status.dart';

import '../../../../support/fake_clock.dart';

/// When the USB copy is due — BR-125.
void main() {
  bool due({DateTime? usb, DateTime? oldest}) =>
      BackupStatus.usbDueAt(tenAm, lastUsbCopyAt: usb, oldestCopyAt: oldest);

  final weekAgo = tenAm.subtract(const Duration(days: 7));

  test('BR-125: is due seven days after the last USB copy, not before', () {
    expect(due(usb: weekAgo), isTrue);
    expect(due(usb: weekAgo.add(const Duration(seconds: 1))), isFalse);
  });

  test('BR-125: is due when the last USB copy is dated after now: the clock '
      'was wrong, and the date says nothing', () {
    final ahead = tenAm.add(const Duration(days: 365));

    expect(due(usb: ahead, oldest: tenAm), isTrue);
  });

  test('BR-125: with no USB copy yet, counts from the oldest copy on the '
      'PC', () {
    expect(due(oldest: weekAgo), isTrue);
    expect(due(oldest: tenAm), isFalse);
    expect(due(), isFalse);
    expect(due(usb: tenAm, oldest: weekAgo), isFalse);
  });
}
