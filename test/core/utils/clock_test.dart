import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/utils/clock.dart';

void main() {
  test('should read the wall clock', () {
    // Arrange
    final before = DateTime.now();

    // Act
    final now = const Clock().now();

    // Assert
    final after = DateTime.now();
    expect(now.isBefore(before), isFalse);
    expect(now.isAfter(after), isFalse);
  });
}
