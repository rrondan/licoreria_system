import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/features/store/constants/store_strings.dart';
import 'package:licoreria_system/features/store/domain/entities/nrus_category.dart';
import 'package:licoreria_system/features/store/presentation/forms/store_field_validators.dart';

import '../../../../support/store_fixtures.dart';

void main() {
  test('BR-121: should ask for the trade name when it is blank', () {
    expect(
      StoreFieldValidators.tradeName(null),
      StoreStrings.tradeNameRequired,
    );
    expect(
      StoreFieldValidators.tradeName('   '),
      StoreStrings.tradeNameRequired,
    );
    expect(StoreFieldValidators.tradeName('Licorería Prueba'), isNull);
  });

  test('BR-121: should ask for the address when it is blank', () {
    expect(StoreFieldValidators.address(null), StoreStrings.addressRequired);
    expect(StoreFieldValidators.address('   '), StoreStrings.addressRequired);
    expect(StoreFieldValidators.address('Av. Ficticia 123'), isNull);
  });

  test('BR-122: should tell a RUC that is short from one that is wrong', () {
    expect(StoreFieldValidators.ruc(null), AppStrings.rucLength);
    expect(StoreFieldValidators.ruc('1000000000'), AppStrings.rucLength);
    expect(StoreFieldValidators.ruc('10000000007'), AppStrings.rucInvalid);
    expect(StoreFieldValidators.ruc(validRuc), isNull);
  });

  test('BR-121: should ask for the category until one is picked', () {
    expect(StoreFieldValidators.category(null), StoreStrings.categoryRequired);
    expect(StoreFieldValidators.category(NrusCategory.category2), isNull);
  });
}
