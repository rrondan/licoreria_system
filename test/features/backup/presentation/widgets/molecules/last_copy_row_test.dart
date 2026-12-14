import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/backup/constants/backup_strings.dart';
import 'package:licoreria_system/features/backup/presentation/widgets/widgets.dart';

import '../../../../../support/widget_host.dart';

void main() {
  testWidgets('should say the day and the 24-hour time', (tester) async {
    await pumpHosted(
      tester,
      LastCopyRow(label: 'Última', copiedAt: DateTime(2026, 12, 12, 22, 5)),
    );

    expect(find.text('sábado 12 dic., 22:05'), findsOneWidget);
  });

  testWidgets('should say that there is none yet, and what is wrong', (
    tester,
  ) async {
    await pumpHosted(
      tester,
      const LastCopyRow(label: 'Última', copiedAt: null, problem: 'lleno'),
    );

    expect(find.text(BackupStrings.never), findsOneWidget);
    expect(find.text('lleno'), findsOneWidget);
  });
}
