import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/printing/data/datasources/printer_data_source.dart';
import 'package:licoreria_system/features/printing/data/datasources/printer_settings_data_source.dart';
import 'package:licoreria_system/features/printing/data/renderers/esc_pos_receipt_renderer.dart';
import 'package:licoreria_system/features/printing/data/repositories/printer_repository_impl.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/fake_clock.dart';

class _MockPrinter extends Mock implements PrinterDataSource {}

class _MockSettings extends Mock implements PrinterSettingsDataSource {}

/// ADR-0028: the printer behind its contract.
void main() {
  late _MockPrinter printer;
  late _MockSettings settings;
  late PrinterRepositoryImpl repository;
  const renderer = EscPosReceiptRenderer();

  setUp(() {
    printer = _MockPrinter();
    settings = _MockSettings();
    repository = PrinterRepositoryImpl(
      printer,
      settings,
      renderer,
      FakeClock(),
    );
  });

  test('should send to the printer she picked', () async {
    // Arrange
    when(settings.requireSelectedPrinter).thenAnswer((_) async => 'EPSON');
    when(() => printer.send(any(), any())).thenAnswer((_) async {});

    // Act
    final result = await repository.send(const [1, 2]);

    // Assert
    expect(result, isA<Success<void, AppError>>());
    verify(() => printer.send('EPSON', const [1, 2])).called(1);
  });

  test('BR-91: what the printer reports comes back as it is', () async {
    // Arrange
    const paperOut = AppError.hardware(
      message: 'La impresora no tiene papel.',
      code: 'printer-status',
      context: null,
    );
    when(settings.requireSelectedPrinter).thenAnswer((_) async => 'EPSON');
    when(() => printer.send(any(), any())).thenThrow(paperOut);

    // Act & Assert
    expect(
      await repository.send(const [1]),
      const Error<void, AppError>(paperOut),
    );
  });

  test('F10 step 3: the test page goes to the printer she picked', () async {
    // Arrange
    when(settings.requireSelectedPrinter).thenAnswer((_) async => 'EPSON');
    when(() => printer.send(any(), any())).thenAnswer((_) async {});

    // Act
    await repository.printTestPage();

    // Assert
    verify(() => printer.send('EPSON', renderer.renderTestPage(at: tenAm)))
        .called(1);
  });
}
