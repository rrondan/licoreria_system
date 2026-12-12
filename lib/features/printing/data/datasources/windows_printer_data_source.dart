import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:licoreria_system/features/printing/data/datasources/printer_data_source.dart';
import 'package:win32/win32.dart';

/// The Windows spooler, written raw — ADR-0028 and
/// `docs/hardware/escpos-printer.md`, "Implementation":
/// `OpenPrinter` → `StartDocPrinter` (`RAW`) → `WritePrinter` →
/// `EndDocPrinter` → `ClosePrinter`, the handle opened and closed per job.
///
/// **Not yet checked on the store's printer** (open question 1, 2026-12-27).
/// What the unit may still change: whether its driver reports paper and
/// power through the spooler's status at all. Many USB receipt drivers do
/// not, and then a job is accepted, sits in Windows' own queue, and the
/// failure is only seen on paper.
class WindowsPrinterDataSource implements PrinterDataSource {
  const WindowsPrinterDataSource();

  // The spooler's status and attribute bits (`winspool.h`), which the win32
  // package does not name.
  static const int _statusError = 0x2;
  static const int _statusPaperJam = 0x8;
  static const int _statusPaperOut = 0x10;
  static const int _statusPaperProblem = 0x40;
  static const int _statusOffline = 0x80;
  static const int _statusNotAvailable = 0x1000;
  static const int _statusDoorOpen = 0x400000;
  static const int _attributeWorkOffline = 0x400;

  @override
  Future<List<String>> installedPrinters() async => using((arena) {
    const flags = PRINTER_ENUM_LOCAL | PRINTER_ENUM_CONNECTIONS;
    final needed = arena<Uint32>();
    final returned = arena<Uint32>();
    // The first call only says how much room the list needs.
    EnumPrinters(flags, null, 4, null, 0, needed, returned);
    if (needed.value == 0) return const <String>[];
    final buffer = arena<Uint8>(needed.value);
    final listed = EnumPrinters(
      flags,
      null,
      4,
      buffer,
      needed.value,
      needed,
      returned,
    );
    if (!listed.value) {
      throw AppError.hardware(
        message: PrintingStrings.printersNotListed,
        code: 'enum-printers',
        context: 'Win32 error ${listed.error}',
      );
    }
    final infos = buffer.cast<PRINTER_INFO_4>();
    return [
      for (var i = 0; i < returned.value; i++)
        infos[i].pPrinterName.toDartString(),
    ];
  });

  @override
  Future<void> send(String printerName, List<int> bytes) async => using((
    arena,
  ) {
    final handle = arena<Pointer>();
    final opened = OpenPrinter(
      printerName.toPcwstr(allocator: arena),
      handle,
      null,
    );
    if (!opened.value) {
      throw AppError.hardware(
        message: PrintingStrings.printerNotFound,
        code: 'open-printer',
        context: '$printerName: Win32 error ${opened.error}',
      );
    }
    final printer = PRINTER_HANDLE(handle.value);
    try {
      _refuseIfNotReady(printer, arena);
      final document = arena<DOC_INFO_1>();
      document.ref
        ..pDocName = PrintingStrings.spoolDocumentName.toPwstr(allocator: arena)
        ..pDatatype = 'RAW'.toPwstr(allocator: arena);
      if (StartDocPrinter(printer, 1, document) == 0) {
        throw const AppError.hardware(
          message: PrintingStrings.printerRefused,
          code: 'start-doc',
          context: null,
        );
      }
      try {
        StartPagePrinter(printer);
        final data = arena<Uint8>(bytes.length);
        data.asTypedList(bytes.length).setAll(0, bytes);
        final written = arena<Uint32>();
        final wrote = WritePrinter(printer, data, bytes.length, written);
        EndPagePrinter(printer);
        if (!wrote || written.value != bytes.length) {
          throw AppError.hardware(
            message: PrintingStrings.printerRefused,
            code: 'write-printer',
            context: '${written.value} of ${bytes.length} bytes',
          );
        }
      } finally {
        EndDocPrinter(printer);
      }
    } finally {
      ClosePrinter(printer);
    }
  });

  /// BR-91: what the spooler knows about the printer, as a refusal she can
  /// act on — before the job, so it is not left in Windows' own queue. A
  /// printer whose state cannot be read is tried anyway.
  void _refuseIfNotReady(PRINTER_HANDLE printer, Arena arena) {
    final needed = arena<Uint32>();
    GetPrinter(printer, 2, null, 0, needed);
    if (needed.value == 0) return;
    final buffer = arena<Uint8>(needed.value);
    if (!GetPrinter(printer, 2, buffer, needed.value, needed).value) return;
    final info = buffer.cast<PRINTER_INFO_2>().ref;
    final status = info.Status;
    bool has(int bit) => status & bit != 0;
    final message = switch (true) {
      _ when has(_statusPaperOut) || has(_statusPaperProblem) =>
        PrintingStrings.paperOut,
      _ when has(_statusDoorOpen) => PrintingStrings.coverOpen,
      _
          when has(_statusOffline) ||
              has(_statusNotAvailable) ||
              info.Attributes & _attributeWorkOffline != 0 =>
        PrintingStrings.printerOffline,
      _ when has(_statusPaperJam) || has(_statusError) =>
        PrintingStrings.printerError,
      _ => null,
    };
    if (message != null) {
      throw AppError.hardware(
        message: message,
        code: 'printer-status',
        context: 'status 0x${status.toRadixString(16)}',
      );
    }
  }
}
