import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/atoms.dart';

import '../../../../../support/widget_host.dart';

void main() {
  testWidgets('should show the figure with its unit', (tester) async {
    await pumpHosted(
      tester,
      const StatTile(label: 'Stock', value: '48', unit: 'unidades'),
    );

    expect(find.text('Stock'), findsOneWidget);
    expect(find.text('48 unidades', findRichText: true), findsOneWidget);
  });

  testWidgets('should show the figure alone when it has no unit', (
    tester,
  ) async {
    await pumpHosted(tester, const StatTile(label: 'Mínimo', value: '12'));

    expect(find.text('12', findRichText: true), findsOneWidget);
  });
}
