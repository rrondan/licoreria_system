import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/molecules.dart';

import '../../../../../support/catalog_fixtures.dart';
import '../../../../../support/widget_host.dart';

void main() {
  testWidgets('should show what qualifies the product', (tester) async {
    await pumpHosted(
      tester,
      ProductChips(
        product: buildProduct(
          isActive: false,
          isChillable: true,
          isReturnable: true,
        ),
      ),
    );

    expect(find.text(CatalogStrings.inactive), findsOneWidget);
    expect(find.text(CatalogStrings.chillable), findsOneWidget);
    expect(find.text(CatalogStrings.returnable), findsOneWidget);
  });

  testWidgets('should lead with the stock badge only when asked', (
    tester,
  ) async {
    final low = buildProduct(currentStock: 2, reorderLevel: 12);

    await pumpHosted(tester, ProductChips(product: low));
    expect(find.text(CatalogStrings.belowReorderLevel), findsNothing);

    await pumpHosted(tester, ProductChips(product: low, withStock: true));
    expect(find.text(CatalogStrings.belowReorderLevel), findsOneWidget);
  });
}
