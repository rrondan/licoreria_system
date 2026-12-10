import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/users/domain/usecases/pin_attempt_rules.dart';

/// BR-117: five wrong PINs are free, then a wait of 30 s that doubles up to
/// 15 min. A wait, never a lock-out.
void main() {
  group('waitAfter', () {
    test('should not make her wait within the free attempts', () {
      for (var failures = 0; failures < 5; failures++) {
        expect(PinAttemptRules.waitAfter(failures), Duration.zero);
      }
    });

    test('should wait 30 s after the fifth wrong PIN', () {
      expect(PinAttemptRules.waitAfter(5), const Duration(seconds: 30));
    });

    test('should double the wait with every wrong PIN after that', () {
      expect(PinAttemptRules.waitAfter(6), const Duration(seconds: 60));
      expect(PinAttemptRules.waitAfter(7), const Duration(minutes: 2));
      expect(PinAttemptRules.waitAfter(9), const Duration(minutes: 8));
    });

    test('should stop growing at 15 minutes', () {
      expect(PinAttemptRules.waitAfter(10), const Duration(minutes: 15));
      expect(PinAttemptRules.waitAfter(1000), const Duration(minutes: 15));
    });
  });

  group('describe', () {
    test('should say seconds under two minutes, rounded up', () {
      expect(PinAttemptRules.describe(const Duration(seconds: 30)), '30 s');
      expect(
        PinAttemptRules.describe(const Duration(milliseconds: 29001)),
        '30 s',
      );
      expect(PinAttemptRules.describe(const Duration(seconds: 119)), '119 s');
    });

    test('should say minutes from two minutes on, rounded up', () {
      expect(PinAttemptRules.describe(const Duration(minutes: 2)), '2 min');
      expect(PinAttemptRules.describe(const Duration(seconds: 121)), '3 min');
      expect(PinAttemptRules.describe(const Duration(minutes: 15)), '15 min');
    });
  });
}
