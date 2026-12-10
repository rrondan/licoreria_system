import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/usecases/user_input_rules.dart';

void main() {
  const context = 'test';

  group('name', () {
    test('should accept a name with letters', () {
      expect(UserInputRules.name('Luis', context: context), isNull);
    });

    test('should refuse an empty or blank name', () {
      for (final typed in ['', '   ']) {
        expect(
          UserInputRules.name(typed, context: context)?.message,
          UsersStrings.validationNameRequired,
        );
      }
    });
  });

  group('pin — BR-111', () {
    test('should be four digits long', () {
      expect(UserInputRules.pinLength, 4);
    });

    test('should accept four digits, leading zeros included', () {
      expect(UserInputRules.pin('1234', context: context), isNull);
      expect(UserInputRules.pin('0007', context: context), isNull);
    });

    test('should refuse anything that is not exactly four digits', () {
      for (final typed in ['', '123', '12345', '12a4', ' 123', '١٢٣٤']) {
        expect(
          UserInputRules.pin(typed, context: context)?.code,
          'BR-111',
          reason: typed,
        );
      }
    });
  });

  group('recovery code — BR-116', () {
    test('should normalize what she typed to the stored shape', () {
      expect(
        UserInputRules.normalizeRecoveryCode('recu-pera 2345'),
        'RECUPERA2345',
      );
    });

    test('should accept twelve letters or digits', () {
      expect(
        UserInputRules.recoveryCode('RECUPERA2345', context: context),
        isNull,
      );
    });

    test('should refuse a code of the wrong length', () {
      for (final typed in ['RECUPERA234', 'RECUPERA23456', '']) {
        expect(
          UserInputRules.recoveryCode(typed, context: context)?.code,
          'BR-116',
          reason: typed,
        );
      }
    });
  });
}
