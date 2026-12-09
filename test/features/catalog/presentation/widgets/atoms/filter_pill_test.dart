import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/atoms.dart';

import '../../../../../support/widget_host.dart';

void main() {
  testWidgets('should report a tap and say it is selected', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await pumpHosted(
      tester,
      FilterPill(
        label: 'Todas · 12',
        isSelected: true,
        onPressed: () => taps++,
      ),
    );

    await tester.tap(find.text('Todas · 12'));

    expect(taps, 1);
    expect(
      tester.getSemantics(find.byType(FilterPill)),
      isSemantics(isButton: true, isSelected: true),
    );
    handle.dispose();
  });

  testWidgets('should not say selected when it is not', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpHosted(
      tester,
      FilterPill(
        label: 'Por reponer · 3',
        isSelected: false,
        isWarning: true,
        onPressed: () {},
      ),
    );

    expect(
      tester.getSemantics(find.byType(FilterPill)),
      isSemantics(isButton: true, isSelected: false),
    );
    handle.dispose();
  });
}
