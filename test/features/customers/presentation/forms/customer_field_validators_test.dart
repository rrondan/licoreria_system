import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/customers/constants/customers_strings.dart';
import 'package:licoreria_system/features/customers/presentation/forms/customer_field_validators.dart';

void main() {
  test('a name, where a debt comes from and a reason are written', () {
    expect(CustomerFieldValidators.name(' '), CustomersStrings.nameRequired);
    expect(CustomerFieldValidators.note(null), CustomersStrings.noteRequired);
    expect(CustomerFieldValidators.reason(''), CustomersStrings.reasonRequired);
    expect(CustomerFieldValidators.name('Cliente Uno'), isNull);
  });

  test('BR-83: a payment is more than zero and no more than they owe', () {
    String? payment(String text) =>
        CustomerFieldValidators.payment(text, owed: 4500);
    expect(payment('abc'), CustomersStrings.amountInvalid);
    expect(payment(''), CustomersStrings.amountInvalid);
    expect(payment('0'), CustomersStrings.amountPositive);
    expect(payment('45.01'), 'Solo debe S/ 45.00: no se puede cobrar más.');
    expect(payment('45'), isNull);
  });

  test('BR-82: an empty limit is none', () {
    expect(CustomerFieldValidators.creditLimit(''), isNull);
    expect(CustomerFieldValidators.creditLimit('100'), isNull);
    expect(
      CustomerFieldValidators.creditLimit('1.2.3'),
      CustomersStrings.amountInvalid,
    );
  });
}
