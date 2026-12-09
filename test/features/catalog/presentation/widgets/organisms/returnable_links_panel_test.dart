import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/organisms.dart';

import '../../../../../support/catalog_fixtures.dart';
import '../../../../../support/widget_host.dart';

void main() {
  final unit = buildPackaging(id: 'p1');
  final crate = buildPackaging(
    id: 'p2',
    name: 'Jaba x12',
    factor: 12,
    isDefault: false,
  );
  final bottle = buildProduct(
    id: 'prod-bottle',
    name: 'Botella 650ml retornable',
    isReturnable: true,
    isChillable: false,
  );

  Future<void> pump(WidgetTester tester, ValueChanged<Packaging> onAdd) =>
      pumpHosted(
        tester,
        ReturnableLinksPanel(
          packagings: [unit, crate],
          linksByPackagingId: {
            'p2': [
              buildReturnableLink(
                packagingId: 'p2',
                returnableProductId: 'prod-bottle',
                quantity: 12,
              ),
            ],
          },
          returnableProducts: [bottle],
          onAdd: onAdd,
        ),
      );

  testWidgets('should show each packaging\'s envases with their quantity', (
    tester,
  ) async {
    await pump(tester, (_) {});

    expect(find.text('Botella 650ml retornable × 12'), findsOneWidget);
  });

  testWidgets('should open the packaging whose "Agregar envase" she pressed', (
    tester,
  ) async {
    Packaging? opened;
    await pump(tester, (packaging) => opened = packaging);

    await tester.tap(find.text(CatalogStrings.addReturnableLink).last);

    expect(opened, crate);
  });
}
