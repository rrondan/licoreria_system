import 'package:licoreria_system/features/printing/constants/printing_strings.dart';

/// What the Windows spooler says about a printer, as a refusal she can act on
/// — BR-91.
///
/// Apart from the FFI calls so it can be tested with no printer (PR #12
/// review, 8). The bits are `winspool.h`'s `PRINTER_STATUS_*` and
/// `PRINTER_ATTRIBUTE_WORK_OFFLINE`, which the win32 package does not name.
abstract final class WindowsPrinterStatus {
  static const int paused = 0x1;
  static const int error = 0x2;
  static const int paperJam = 0x8;
  static const int paperOut = 0x10;
  static const int paperProblem = 0x40;
  static const int offline = 0x80;
  static const int notAvailable = 0x1000;
  static const int doorOpen = 0x400000;
  static const int attributeWorkOffline = 0x400;

  /// Why [status] and [attributes] keep it from printing, or `null` when they
  /// do not. The most specific reason first.
  static String? problemOf({required int status, required int attributes}) {
    bool has(int bits) => status & bits != 0;
    return switch (true) {
      _ when has(paperOut | paperProblem) => PrintingStrings.paperOut,
      _ when has(doorOpen) => PrintingStrings.coverOpen,
      _
          when has(offline | notAvailable) ||
              attributes & attributeWorkOffline != 0 =>
        PrintingStrings.printerOffline,
      // A paused printer takes the job and keeps it in Windows' own queue: it
      // would count as printed with no paper coming out.
      _ when has(paused) => PrintingStrings.printerPaused,
      _ when has(paperJam | error) => PrintingStrings.printerError,
      _ => null,
    };
  }
}
