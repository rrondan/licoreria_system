import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/auth/user_role.dart';

/// ADR-0036 decision 2: the whole permission model is a pure function of the
/// role. Listed exhaustively so that adding a permission forces a decision here.
void main() {
  test('BR-110: the administrator can do everything', () {
    for (final permission in Permission.values) {
      expect(UserRole.admin.can(permission), isTrue, reason: '$permission');
    }
  });

  test(
    'BR-110: the assistant cannot edit the catalog, see reports, record '
    'purchases on their own, manage users or customers, void the others\' '
    'sales or tab payments, configure the printer, or manage the backups',
    () {
      for (final permission in Permission.values) {
        expect(
          UserRole.assistant.can(permission),
          isFalse,
          reason: '$permission',
        );
      }
    },
  );

  test('should read the role back from its stored name', () {
    expect(UserRole.fromName('admin'), UserRole.admin);
    expect(UserRole.fromName('assistant'), UserRole.assistant);
    expect(() => UserRole.fromName('owner'), throwsStateError);
  });
}
