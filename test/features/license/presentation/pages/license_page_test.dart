import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/license/license_status.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/license/constants/license_strings.dart';
import 'package:licoreria_system/features/license/domain/entities/loaded_license.dart';
import 'package:licoreria_system/features/license/presentation/bloc/license_bloc.dart';
import 'package:licoreria_system/features/license/presentation/pages/license_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/license_fixtures.dart';
import '../../../../support/license_mocks.dart';
import '../../../../support/widget_host.dart';

/// Licencia, on the store PC's screen, with its bloc.
void main() {
  late MockLicenseRepository licenses;
  late MockLoadLicenseUseCase load;
  late FakeLicensing licensing;

  final until = DateTime(2027, 3, 26);

  setUp(() {
    licenses = MockLicenseRepository();
    load = MockLoadLicenseUseCase();
    licensing = FakeLicensing();
    when(licenses.watchStatus).thenAnswer((_) => licensing.watchStatus());
    when(licenses.readPcCode)
        .thenAnswer((_) async => const Success(testPcCode));
  });

  Future<void> pump(WidgetTester tester, [LicenseStatus? status]) async {
    await loadAppFont(tester);
    if (status != null) licensing.status = status;
    final bloc = LicenseBloc(licenses, load)..add(const LicenseEvent.opened());
    addTearDown(bloc.close);
    await pumpHosted(
      tester,
      BlocProvider.value(value: bloc, child: const LicensePageBody()),
    );
    await tester.pumpAndSettle();
  }

  void answerWith(Result<LoadedLicense, AppError> result) =>
      when(() => load(any())).thenAnswer((_) async => result);

  void refuseWith(String message) => answerWith(
    Error(AppError.business(message: message, code: null, context: null)),
  );

  final field = find.byType(TextField);
  final loadButton = find.widgetWithText(
    FilledButton,
    LicenseStrings.loadLicense,
  );
  final copyButton = find.widgetWithText(
    OutlinedButton,
    LicenseStrings.copyCode,
  );
  bool isOn(WidgetTester tester, Finder button) =>
      tester.widget<ButtonStyleButton>(button).enabled;
  String typed(WidgetTester tester) =>
      tester.widget<TextField>(field).controller!.text;
  bool hasFocus(WidgetTester tester) =>
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus;

  testWidgets('BR-128: should say what each status means', (tester) async {
    final today = DateTime(2027, 4, 20);
    final texts = {
      const LicenseStatus.none(): 'Esta computadora no tiene licencia.',
      LicenseStatus.active(until: until):
          'Licencia activa. Vence el 26/03/2027.',
      LicenseStatus.expiring(until: until, isLastDay: false):
          'La licencia vence el 26/03/2027. Si cargas la renovación antes, no '
          'pierdes los días que quedan.',
      LicenseStatus.grace(until: until):
          'La licencia venció el 26/03/2027. Puedes vender hasta el '
          '02/04/2027.',
      LicenseStatus.expired(until: until, now: today):
          'La licencia venció el 26/03/2027. La computadora dice que hoy es '
          '20/04/2027: si no es la fecha correcta, corrígela en Windows.',
      LicenseStatus.clockBehind(now: today):
          'La computadora dice que hoy es 20/04/2027, pero el programa ya se '
          'usó después de esa fecha. Corrígela en Windows. Si la fecha está '
          'bien, pide una licencia nueva.',
      const LicenseStatus.unreadable():
          'No se pudo leer la licencia. Cierra el programa y vuelve a '
          'abrirlo. Si sigue igual, carga la licencia otra vez.',
      const LicenseStatus.notRequired():
          'Esta es la versión de demostración: no necesita licencia.',
    };
    await pump(tester);
    for (final MapEntry(key: status, value: text) in texts.entries) {
      licensing.status = status;
      await tester.pumpAndSettle();

      expect(find.text(text), findsOneWidget, reason: '$status');
      expect(
        tester.widget<Text>(find.text(text)).style,
        status.sells ? AppTextStyles.bodyStrong : AppTextStyles.error,
      );
      expect(isOn(tester, loadButton), isTrue);
    }
    expect(
      find.text(
        'La licencia permite vender en esta computadora hasta una fecha. Sin '
        'ella, todo lo demás sigue funcionando.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('should say that it is loading', (tester) async {
    when(licenses.watchStatus).thenAnswer((_) => const Stream.empty());
    await pump(tester);

    expect(find.text('Cargando…'), findsOneWidget);
    expect(loadButton, findsNothing);
  });

  testWidgets('BR-128: should show the code and copy it', (tester) async {
    // Arrange
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pump(tester);
    expect(find.text('Código de esta computadora'), findsOneWidget);
    expect(find.text(testPcCode), findsOneWidget);
    expect(
      find.text(
        'Envía este código a quien instaló el programa. Te responderá con la '
        'licencia.',
      ),
      findsOneWidget,
    );

    // Act
    await tester.tap(copyButton);
    await tester.pumpAndSettle();

    // Assert
    expect(copied, testPcCode);
    expect(find.text('Código copiado.'), findsOneWidget);
  });

  testWidgets('BR-128: with no code, both buttons should be off, and Enter do '
      'nothing', (tester) async {
    // Arrange
    when(licenses.readPcCode).thenAnswer(
      (_) async => const Error(
        AppError.persistence(message: 'x', code: null, context: null),
      ),
    );
    await pump(tester, const LicenseStatus.unreadable());

    // Assert
    expect(
      find.text(
        'No se pudo leer el código de esta computadora. Cierra el programa y '
        'vuelve a abrirlo.',
      ),
      findsOneWidget,
    );
    expect(find.text('Código de esta computadora'), findsNothing);
    expect(find.textContaining('No se pudo leer la licencia'), findsNothing);
    expect(isOn(tester, copyButton), isFalse);
    expect(isOn(tester, loadButton), isFalse);

    // Act
    await tester.enterText(field, 'LIC1:a:b');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    verifyNever(() => load(any()));
  });

  testWidgets('BR-128: the field should have the focus, and Enter load what '
      'was pasted, line breaks and all', (tester) async {
    // Arrange
    answerWith(Success(LoadedLicense(until: until, hasEnded: false)));
    await pump(tester, const LicenseStatus.none());
    expect(hasFocus(tester), isTrue);
    expect(find.text('Pega aquí la licencia'), findsOneWidget);

    // Act
    await tester.enterText(field, 'LIC1:a\n:b ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    // Assert
    final loaded = verify(() => load(captureAny())).captured.single as String;
    expect(loaded.replaceAll(RegExp(r'\s'), ''), 'LIC1:a:b');
    expect(find.text('Licencia cargada. Vence el 26/03/2027.'), findsOneWidget);
    expect(typed(tester), isEmpty);
    expect(hasFocus(tester), isTrue);
  });

  testWidgets('BR-119: the field should stop at 1,000 characters', (
    tester,
  ) async {
    await pump(tester);

    await tester.enterText(field, 'A' * 1200);
    await tester.pump();

    expect(typed(tester), hasLength(1000));
    expect(find.text('1000/1000'), findsOneWidget);
  });

  testWidgets('BR-128: a refusal should go under the field, with the text '
      'still there, until she changes it', (tester) async {
    refuseWith(LicenseStrings.badSignature);
    await pump(tester, const LicenseStatus.none());

    await tester.enterText(field, 'LIC1:a:b');
    await tester.tap(loadButton);
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: field,
        matching: find.text(LicenseStrings.badSignature),
      ),
      findsOneWidget,
    );
    expect(typed(tester), 'LIC1:a:b');
    expect(hasFocus(tester), isTrue);
    await tester.enterText(field, 'LIC1:a:c');
    await tester.pumpAndSettle();
    expect(find.text(LicenseStrings.badSignature), findsNothing);
  });

  testWidgets('BR-128: an expired one accepted should empty the field and say '
      'so', (tester) async {
    answerWith(Success(LoadedLicense(until: until, hasEnded: true)));
    await pump(tester, const LicenseStatus.none());

    await tester.enterText(field, 'LIC1:a:b');
    await tester.tap(loadButton);
    await tester.pumpAndSettle();

    expect(
      find.text('Licencia cargada, pero venció el 26/03/2027.'),
      findsOneWidget,
    );
    expect(typed(tester), isEmpty);
  });

  testWidgets('while it loads, the button should be off and Enter do '
      'nothing', (tester) async {
    final answer = Completer<Result<LoadedLicense, AppError>>();
    when(() => load(any())).thenAnswer((_) => answer.future);
    await pump(tester);
    await tester.enterText(field, 'LIC1:a:b');
    await tester.tap(loadButton);
    await tester.pump();

    expect(isOn(tester, loadButton), isFalse);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    answer.complete(Success(LoadedLicense(until: until, hasEnded: false)));
    await tester.pumpAndSettle();
    verify(() => load(any())).called(1);
    expect(isOn(tester, loadButton), isTrue);
  });

  testWidgets('leaving should drop what it said and keep what was '
      'pasted', (tester) async {
    // Arrange
    answerWith(Success(LoadedLicense(until: until, hasEnded: false)));
    await pump(tester);
    await tester.enterText(field, 'LIC1:a:b');
    await tester.tap(loadButton);
    await tester.pumpAndSettle();
    await tester.enterText(field, 'LIC1:otra');
    await tester.pump();
    expect(find.textContaining('Licencia cargada'), findsOneWidget);

    // Act
    await setTabShown(tester, shown: false);
    await setTabShown(tester, shown: true);

    // Assert
    expect(find.textContaining('Licencia cargada'), findsNothing);
    expect(typed(tester), 'LIC1:otra');
  });

  testWidgets('should fit the store PC with everything it can say', (
    tester,
  ) async {
    refuseWith(LicenseStrings.notWhole);
    await pump(tester, LicenseStatus.clockBehind(now: DateTime(2027, 4, 20)));
    await tester.enterText(field, 'A' * 1000);
    await tester.tap(copyButton);
    await tester.tap(loadButton);
    await tester.pumpAndSettle();

    final list = tester.state<ScrollableState>(
      find.descendant(
        of: find.byType(ListView),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        ),
      ),
    );
    expect(list.position.maxScrollExtent, 0);
  });
}
