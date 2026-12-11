import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:licoreria_system/features/printing/data/datasources/windows_printer_status.dart';

/// BR-91: the spooler's bits as a reason she can act on.
void main() {
  String? problem(int status, [int attributes = 0]) =>
      WindowsPrinterStatus.problemOf(status: status, attributes: attributes);

  test('a ready printer has no problem', () {
    expect(problem(0), isNull);
    // Printing (0x400) and power save (0x1000000) are not reasons to refuse.
    expect(problem(0x400), isNull);
    expect(problem(0x1000000), isNull);
  });

  test('each bit should say what is wrong', () {
    expect(problem(0x10), PrintingStrings.paperOut);
    expect(problem(0x40), PrintingStrings.paperOut);
    expect(problem(0x400000), PrintingStrings.coverOpen);
    expect(problem(0x80), PrintingStrings.printerOffline);
    expect(problem(0x1000), PrintingStrings.printerOffline);
    expect(problem(0x1), PrintingStrings.printerPaused);
    expect(problem(0x8), PrintingStrings.printerError);
    expect(problem(0x2), PrintingStrings.printerError);
  });

  test('"Use printer offline" in Windows counts as disconnected', () {
    expect(problem(0, 0x400), PrintingStrings.printerOffline);
  });

  test('should give the reason she can fix over the generic error', () {
    expect(problem(0x2 | 0x10), PrintingStrings.paperOut);
    expect(problem(0x2 | 0x400000), PrintingStrings.coverOpen);
  });
}
