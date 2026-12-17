import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/supplier_input_rules.dart';

/// What the supplier dialog and the save use case both check — BR-127,
/// BR-122.
void main() {
  String? name(String text) =>
      SupplierInputRules.name(text, context: 'test')?.message;
  String? ruc(String text) =>
      SupplierInputRules.ruc(text, context: 'test')?.message;

  test('BR-127: a supplier has a name', () {
    expect(name(''), PurchasesStrings.supplierNameRequired);
    expect(name('   '), PurchasesStrings.supplierNameRequired);
    expect(name('Distribuidora Demo SAC'), isNull);
  });

  test('BR-122: a RUC typed is checked; none at all is fine', () {
    expect(ruc('2000000000'), AppStrings.rucLength);
    expect(ruc('20000000002'), AppStrings.rucInvalid);
    expect(ruc(' 20000000001 '), isNull);
    expect(ruc(''), isNull);
    expect(ruc('   '), isNull);
  });

  test('an optional text is stored trimmed, and blank as nothing', () {
    expect(SupplierInputRules.optional('  '), isNull);
    expect(SupplierInputRules.optional(''), isNull);
    expect(SupplierInputRules.optional(' Trae los martes '), 'Trae los martes');
  });
}
