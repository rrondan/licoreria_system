import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/features/cash/domain/usecases/cash_input_rules.dart';

import '../../../../support/user_fixtures.dart';

void main() {
  const context = 'test';

  test('signedInUser should give the id of whoever is signed in', () {
    final who = CashInputRules.signedInUser(signedInAdmin(), context: context);
    expect(who.userId, 'user-admin');
    expect(who.error, isNull);
  });

  test('signedInUser should refuse with BR-112 when nobody is', () {
    final who = CashInputRules.signedInUser(CurrentUser(), context: context);
    expect(who.userId, isNull);
    expect(who.error?.code, 'BR-112');
  });

  test('notNegative should accept zero and refuse below it', () {
    expect(CashInputRules.notNegative(0, context: context), isNull);
    expect(CashInputRules.notNegative(-1, context: context), isNotNull);
  });

  test('positive should refuse zero', () {
    expect(CashInputRules.positive(1, context: context), isNull);
    expect(CashInputRules.positive(0, context: context), isNotNull);
  });

  test('reason should refuse blank text (BR-73)', () {
    expect(CashInputRules.reason('Pago', context: context), isNull);
    expect(CashInputRules.reason('  ', context: context)?.code, 'BR-73');
  });
}
