import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/presentation/forms/supplier_field_validators.dart';

void main() {
  test('BR-127: should ask for the name when it is blank', () {
    expect(
      SupplierFieldValidators.name(null),
      PurchasesStrings.supplierNameRequired,
    );
    expect(
      SupplierFieldValidators.name('   '),
      PurchasesStrings.supplierNameRequired,
    );
    expect(SupplierFieldValidators.name('Distribuidora Demo SAC'), isNull);
  });

  test('BR-122: should take no RUC, and tell a short one from a wrong '
      'one', () {
    expect(SupplierFieldValidators.ruc(null), isNull);
    expect(SupplierFieldValidators.ruc(''), isNull);
    expect(SupplierFieldValidators.ruc('2000000000'), AppStrings.rucLength);
    expect(SupplierFieldValidators.ruc('20000000002'), AppStrings.rucInvalid);
    expect(SupplierFieldValidators.ruc('20000000001'), isNull);
  });
}
