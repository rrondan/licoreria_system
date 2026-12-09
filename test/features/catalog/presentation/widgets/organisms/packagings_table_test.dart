import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/organisms.dart';

import '../../../../../support/catalog_fixtures.dart';
import '../../../../../support/widget_host.dart';

/// The whole row opens the dialog (ADR-0038 §5 item 10).
void main() {
  final unit = buildPackaging(id: 'p1');
  final crate = buildPackaging(
    id: 'p2',
    name: 'Jaba x12',
    factor: 12,
    isDefault: false,
    isActive: false,
    barcode: null,
  );

  testWidgets('should open the packaging from anywhere on its row', (
    tester,
  ) async {
    Packaging? opened;
    await pumpHosted(
      tester,
      PackagingsTable(
        packagings: [unit, crate],
        basePackagingId: 'p1',
        onAdd: () {},
        onEdit: (packaging) => opened = packaging,
      ),
    );

    // The barcode cell, not the name: anywhere on the row.
    await tester.tap(find.text(CatalogStrings.noBarcode));

    expect(opened, crate);
  });

  testWidgets('should mark the base and the inactive packaging', (
    tester,
  ) async {
    await pumpHosted(
      tester,
      PackagingsTable(
        packagings: [unit, crate],
        basePackagingId: 'p1',
        onAdd: () {},
        onEdit: (_) {},
      ),
    );

    expect(find.text(CatalogStrings.basePackagingBadge), findsOneWidget);
    expect(find.text(CatalogStrings.inactivePackaging), findsOneWidget);
    // No per-row buttons any more.
    expect(find.text(CatalogStrings.editProduct), findsNothing);
  });
}
