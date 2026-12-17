import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/store/domain/usecases/store_input_rules.dart';

/// The RUC's cases (BR-122) moved with its check to
/// `test/core/ruc/ruc_rules_test.dart`.
void main() {
  test('BR-11: should offer the whole hours from 2:00 to 9:00 and no '
      'other', () {
    expect(StoreInputRules.cutoffOptions, [
      120, 180, 240, 300, 360, 420, 480, 540, //
    ]);
    expect(StoreInputRules.cutoff(300, context: 'test'), isNull);
    for (final minutes in [0, 60, 330, 600]) {
      expect(
        StoreInputRules.cutoff(minutes, context: 'test')?.code,
        'BR-11',
        reason: '$minutes',
      );
    }
  });
}
