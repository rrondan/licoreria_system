import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/product_name_rule.dart';

void main() {
  test('should return the name trimmed', () {
    // Arrange & Act
    final checked = ProductNameRule.check('  Pisco Quebranta ', context: 'T');

    // Assert
    expect(checked.name, 'Pisco Quebranta');
    expect(checked.error, isNull);
  });

  test('should refuse a blank name, with the message the forms show', () {
    // Arrange & Act
    final checked = ProductNameRule.check('   ', context: 'T');

    // Assert
    expect(checked.name, isNull);
    expect(checked.error?.code, 'name');
    expect(checked.error?.message, CatalogStrings.validationNameRequired);
  });
}
