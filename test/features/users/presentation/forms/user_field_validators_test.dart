import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/presentation/forms/user_field_validators.dart';

void main() {
  group('name', () {
    test('should ask for a name when it is blank', () {
      expect(
        UserFieldValidators.name('   '),
        UsersStrings.validationNameRequired,
      );
    });

    test('should accept a name', () {
      expect(UserFieldValidators.name('Rosa'), isNull);
    });
  });

  group('pin — BR-111', () {
    test('should reject a PIN that is not four digits', () {
      expect(UserFieldValidators.pin('123'), UsersStrings.validationPinFormat);
      expect(UserFieldValidators.pin('12a4'), UsersStrings.validationPinFormat);
    });

    test('should accept four digits', () {
      expect(UserFieldValidators.pin('0420'), isNull);
    });
  });

  group('confirmationOf', () {
    test('should report a typo against the first PIN', () {
      final validator = UserFieldValidators.confirmationOf(() => '1234');

      expect(validator('1243'), UsersStrings.validationPinMismatch);
    });

    test('should accept the same PIN', () {
      final validator = UserFieldValidators.confirmationOf(() => '1234');

      expect(validator('1234'), isNull);
    });
  });

  group('recoveryCode — BR-116', () {
    test('should accept the code with or without dashes, in any case', () {
      expect(UserFieldValidators.recoveryCode('RECUPERA2345'), isNull);
      expect(UserFieldValidators.recoveryCode('recu-pera-2345'), isNull);
    });

    test('should reject an incomplete code', () {
      expect(
        UserFieldValidators.recoveryCode('RECU-PERA'),
        UsersStrings.validationRecoveryCodeFormat,
      );
    });
  });
}
