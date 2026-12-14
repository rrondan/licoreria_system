import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/newer_database_exception.dart';
import 'package:licoreria_system/core/startup/startup_failure_app.dart';

void main() {
  Future<void> pump(WidgetTester tester, Object error) async {
    tester.view
      ..physicalSize = const Size(1366, 768)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(StartupFailureApp(error: error));
  }

  testWidgets('should ask for the newer version when the data is from one', (
    tester,
  ) async {
    // Act
    await pump(
      tester,
      const NewerDatabaseException(fileVersion: 9, appVersion: 8),
    );

    // Assert
    expect(
      find.text('Esta versión de Licorería es más antigua que tus datos'),
      findsOneWidget,
    );
    expect(
      find.text(
        'No se cambió nada. Instala la versión más nueva para continuar.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('should say what to do, and not the technical reason, for any '
      'other failure', (tester) async {
    // Act
    await pump(tester, StateError('disk I/O error'));

    // Assert
    expect(find.text('Licorería no pudo abrir'), findsOneWidget);
    expect(find.textContaining('avisa al técnico'), findsOneWidget);
    expect(find.textContaining('disk I/O error'), findsNothing);
  });
}
