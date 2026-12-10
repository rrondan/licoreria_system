import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/user_role.dart';

void main() {
  test('should keep the names the users.role CHECK allows', () {
    expect(UserRole.values.map((role) => role.name), ['admin', 'assistant']);
  });

  test('fromName should read back every stored role', () {
    for (final role in UserRole.values) {
      expect(UserRole.fromName(role.name), role);
    }
  });

  test('fromName should throw on a value the column cannot hold, never '
      'default', () {
    expect(() => UserRole.fromName('owner'), throwsStateError);
  });
}
