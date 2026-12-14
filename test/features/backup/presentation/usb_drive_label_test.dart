import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/backup/presentation/usb_drive_label.dart';

import '../../../support/backup_fixtures.dart';

void main() {
  test('should name a stick as Windows does, also one with no name', () {
    expect(knownStick.displayName, 'VENTAS (E:)');
    expect(newStick.displayName, 'Memoria USB (F:)');
  });
}
