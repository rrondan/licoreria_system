@TestOn('windows')
library;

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
}
