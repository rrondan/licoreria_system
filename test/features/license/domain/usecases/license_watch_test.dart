import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/license/domain/usecases/license_watch.dart';

import '../../../../support/license_mocks.dart';

void main() {
  testWidgets('BR-128: should check on start and then every minute, '
      'once', (tester) async {
    // Arrange
    final licensing = FakeLicensing();
    final watch = LicenseWatch(licensing);
    addTearDown(watch.stop);

    // Act & Assert
    await watch.start();
    expect(licensing.checks, 1);
    await tester.pump(const Duration(seconds: 59));
    expect(licensing.checks, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(licensing.checks, 2);

    // Started twice, it still checks once a minute.
    await watch.start();
    expect(licensing.checks, 3);
    await tester.pump(const Duration(minutes: 1));
    expect(licensing.checks, 4);
    await watch.stop();
  });
}
