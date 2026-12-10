import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/user_role.dart';

import '../../support/user_fixtures.dart';

void main() {
  test('isAdmin should be true for the administrator only', () {
    expect(buildUser().isAdmin, isTrue);
    expect(buildUser(role: UserRole.assistant).isAdmin, isFalse);
  });

  test('should compare by value', () {
    expect(buildUser(), buildUser());
    expect(buildUser(), isNot(buildUser(name: 'Luis')));
  });
}
