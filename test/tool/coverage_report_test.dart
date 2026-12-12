import 'package:flutter_test/flutter_test.dart';

import '../../tool/src/coverage_report.dart';

void main() {
  test('should count versioned files only and name the ones not loaded', () {
    final report = coverageReport(
      [
        r'SF:lib\core\a.dart',
        'LF:3',
        'LH:2',
        'end_of_record',
        'SF:lib/core/b.freezed.dart',
        'LF:100',
        'LH:0',
        'end_of_record',
        'SF:lib/core/c.dart',
        'LF:1',
        'LH:1',
        'end_of_record',
      ].join('\n'),
      [
        'lib/core/a.dart',
        'lib/core/b.freezed.dart',
        'lib/core/c.dart',
        'lib/main.dart',
      ],
    );

    expect(report, startsWith('## Coverage: 75.0 % (3 of 4 lines)'));
    expect(report, contains('| `lib/core/a.dart` | 66.7 % |'));
    expect(report, contains('- `lib/main.dart`'));
    expect(report, isNot(contains('freezed')));
  });
}
