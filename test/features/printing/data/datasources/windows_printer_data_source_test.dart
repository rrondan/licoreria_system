@TestOn('windows')
library;

import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:licoreria_system/features/printing/data/datasources/windows_printer_data_source.dart';

/// What the Windows spooler answers with no printer at hand. Nothing here
/// prints; the store's own printer is checked by hand (open question 1).
void main() {
  const printer = WindowsPrinterDataSource();

  test('a printer Windows does not have is refused in words she can act '
      'on, from the isolate that asked', () async {
    await expectLater(
      printer.send('Impresora que no existe (prueba)', const [0x0A]),
      throwsA(
        isA<HardwareError>()
            .having(
              (e) => e.message,
              'message',
              PrintingStrings.printerNotFound,
            )
            .having((e) => e.context, 'context', contains('Win32 error')),
      ),
    );
  });

  // Found driving the first-run setup, which ends on the printer (D22): with
  // the app busy, the error of the sizing call was read as 0.
  test('should list the printers every time while the app is busy', () async {
    // Arrange — a PC with no spooler has nothing to list, busy or not.
    try {
      await printer.installedPrinters();
    } on HardwareError catch (error) {
      markTestSkipped('Windows lists no printers here: $error');
      return;
    }
    final load = [for (var i = 0; i < 6; i++) Isolate.run(_keepBusy)];
    var isBusy = true;
    final finished = Future.wait(load).whenComplete(() => isBusy = false);

    // Act
    final failures = <HardwareError>[];
    while (isBusy) {
      try {
        await printer.installedPrinters();
      } on HardwareError catch (error) {
        failures.add(error);
      }
    }
    await finished;

    // Assert
    expect(failures, isEmpty);
  });
}

/// Allocates for two seconds, so that the garbage collector keeps stopping
/// every isolate of the process.
void _keepBusy() {
  final watch = Stopwatch()..start();
  var kept = <List<int>>[];
  while (watch.elapsed < const Duration(seconds: 2)) {
    kept.add(List.filled(1000, 1));
    if (kept.length > 2000) kept = [];
  }
}
