import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/backup/constants/backup_strings.dart';
import 'package:licoreria_system/features/backup/presentation/widgets/widgets.dart';

import '../../../../../support/backup_fixtures.dart';
import '../../../../../support/widget_host.dart';

void main() {
  testWidgets('should name the stick and copy to it', (tester) async {
    // Arrange
    var chosen = 0;
    await pumpHosted(
      tester,
      UsbDriveRow(drive: knownStick, onChosen: () => chosen++),
    );

    // Act
    await tester.tap(find.text(BackupStrings.copyHere));

    // Assert
    expect(find.text('VENTAS (E:)'), findsOneWidget);
    expect(chosen, 1);
  });
}
