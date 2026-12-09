import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/molecules.dart';

import '../../../../../support/catalog_fixtures.dart';
import '../../../../../support/widget_host.dart';

void main() {
  final crate = buildPackaging(
    name: 'Jaba x12',
    factor: 12,
    type: PackagingType.purchase,
    chilledSurcharge: 500,
    isActive: false,
  );

  testWidgets('should show only what a table has no column for', (
    tester,
  ) async {
    await pumpHosted(tester, PackagingChips(packaging: crate, isBase: true));

    expect(find.text(CatalogStrings.basePackagingBadge), findsOneWidget);
    expect(find.text(CatalogStrings.inactivePackaging), findsOneWidget);
    expect(find.text(CatalogStrings.defaultPackaging), findsNothing);
    expect(find.text(CatalogStrings.purchaseOnly), findsNothing);
  });

  testWidgets('should add the default, purchase-only and surcharge pills '
      'when detailed, then the trailing widgets', (tester) async {
    await pumpHosted(
      tester,
      PackagingChips(
        packaging: crate,
        detailed: true,
        trailing: const [Text('trailing')],
      ),
    );

    expect(find.text(CatalogStrings.defaultPackaging), findsOneWidget);
    expect(find.text(CatalogStrings.purchaseOnly), findsOneWidget);
    expect(find.textContaining('5.00'), findsOneWidget);
    expect(find.text('trailing'), findsOneWidget);
  });
}
