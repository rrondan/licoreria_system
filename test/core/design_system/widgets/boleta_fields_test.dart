import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/constants/boleta_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/widgets/boleta_fields.dart';

import '../../../support/widget_host.dart';

/// ADR-0039: a field's message wraps and is never cut. Measured with the app's
/// own font: the test font is much wider, so it would cut what the store sees
/// whole.
void main() {
  late BoletaFieldsController controller;

  setUpAll(() async {
    final bytes = await File('assets/fonts/archivo/Archivo-Regular.ttf')
        .readAsBytes();
    await (FontLoader(
      'Archivo',
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  });

  setUp(() => controller = BoletaFieldsController());

  tearDown(() => controller.dispose());

  /// The fields as wide as a dialog gives them, saved with nothing typed.
  Future<void> saveEmpty(
    WidgetTester tester, {
    required double width,
    bool showsIdNumber = true,
  }) async {
    final form = GlobalKey<FormState>();
    await pumpHosted(
      tester,
      Center(
        child: SizedBox(
          width: width,
          child: Form(
            key: form,
            child: BoletaFields(
              controller: controller,
              showsIdNumber: showsIdNumber,
              idNumberRequiredOver: showsIdNumber ? 70000 : null,
            ),
          ),
        ),
      ),
    );
    form.currentState!.validate();
    await tester.pumpAndSettle();
  }

  void expectWhole(WidgetTester tester, String message) {
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: find.text(message), matching: find.byType(RichText)),
    );
    expect(paragraph.didExceedMaxLines, isFalse, reason: message);
  }

  final idNumberRequired = AppStrings.replace(BoletaStrings.idNumberRequired, {
    'amount': 'S/ 700.00',
  });

  testWidgets('no message is cut at checkout', (tester) async {
    await saveEmpty(
      tester,
      width: AppSpacing.checkoutDialogWidth - AppSpacing.xl * 2,
    );

    expectWhole(tester, BoletaStrings.seriesInvalid);
    expectWhole(tester, BoletaStrings.numberInvalid);
    expectWhole(tester, idNumberRequired);
  });

  testWidgets('no message is cut in Ventas', (tester) async {
    await saveEmpty(tester, width: AppSpacing.exchangeDialogWidth);

    expectWhole(tester, BoletaStrings.seriesInvalid);
    expectWhole(tester, BoletaStrings.numberInvalid);
    expectWhole(tester, idNumberRequired);
  });

  testWidgets('no message is cut at the close', (tester) async {
    await saveEmpty(
      tester,
      width: (AppSpacing.checkoutDialogWidth - AppSpacing.xl) / 2,
      showsIdNumber: false,
    );

    expectWhole(tester, BoletaStrings.seriesInvalid);
    expectWhole(tester, BoletaStrings.numberInvalid);
  });
}
