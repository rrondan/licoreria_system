import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/tab/tab_limit.dart';

void main() {
  test('BR-82: a limit is passed above it, and 0 is no limit', () {
    expect(TabLimit.isExceeded(balance: 10000, limit: 10000), isFalse);
    expect(TabLimit.isExceeded(balance: 10001, limit: 10000), isTrue);
    expect(TabLimit.isExceeded(balance: 999999, limit: 0), isFalse);
    expect(TabLimit.isExceeded(balance: -500, limit: 100), isFalse);
  });
}
