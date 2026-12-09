import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/atoms.dart';

import '../../../../../support/widget_host.dart';

void main() {
  testWidgets('should report a tap and read as one of a group', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await pumpHosted(
      tester,
      ChoiceButton(label: 'Cerveza', isSelected: true, onPressed: () => taps++),
    );

    await tester.tap(find.text('Cerveza'));

    expect(taps, 1);
    expect(
      tester.getSemantics(find.byType(ChoiceButton)),
      isSemantics(
        isButton: true,
        isSelected: true,
        isInMutuallyExclusiveGroup: true,
      ),
    );
    handle.dispose();
  });
}
