import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/atoms.dart';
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

  testWidgets('BR-114: should lead the attributes with Por revisar', (
    tester,
  ) async {
    await pumpHosted(
      tester,
      ProductChips(
        product: buildProduct(
          isActive: false,
          isChillable: true,
          pendingReview: true,
        ),
      ),
    );

    final labels = tester
        .widgetList<InfoChip>(find.byType(InfoChip))
        .map((chip) => chip.label);
    expect(labels, [
      'Por revisar',
      CatalogStrings.inactive,
      CatalogStrings.chillable,
    ]);
  });

  testWidgets('BR-114: should draw Por revisar neutral and outlined', (
    tester,
  ) async {
    await pumpHosted(
      tester,
      ProductChips(product: buildProduct(pendingReview: true)),
    );

    final chip = tester.widget<InfoChip>(
      find.widgetWithText(InfoChip, 'Por revisar'),
    );
    expect(chip.color, AppColors.inactive);
    expect(chip.background, isNull);
  });
}
