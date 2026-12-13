import 'dart:ffi';
import 'dart:isolate';

import 'package:ffi/ffi.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:licoreria_system/features/printing/data/datasources/printer_data_source.dart';
import 'package:licoreria_system/features/printing/data/datasources/windows_printer_status.dart';
import 'package:win32/win32.dart';

/// The Windows spooler, written raw — ADR-0028 and
/// `docs/hardware/escpos-printer.md`, "Implementation":
/// `OpenPrinter` → `StartDocPrinter` (`RAW`) → `WritePrinter` →
/// `EndDocPrinter` → `ClosePrinter`, the handle opened and closed per job.
///
/// **Every call runs in an isolate of its own.** They block until Windows
/// answers, and an unreachable network printer may take many seconds: on the
/// main isolate the whole window would freeze with a customer waiting (PR #12
/// review, 5).
///
/// **Not yet checked on the store's printer** (open question 1, 2026-12-27).
/// What the unit may still change: whether its driver reports paper and
/// power through the spooler's status at all. Many USB receipt drivers do
/// not, and then a job is accepted, sits in Windows' own queue, and the
/// failure is only seen on paper.
class WindowsPrinterDataSource implements PrinterDataSource {
  const WindowsPrinterDataSource();

  @override
  Future<List<String>> installedPrinters() => Isolate.run(_list);

  @override
  Future<void> send(String printerName, List<int> bytes) =>
      Isolate.run(() => _send(printerName, bytes));

  static List<String> _list() => using((arena) {
    const flags = PRINTER_ENUM_LOCAL | PRINTER_ENUM_CONNECTIONS;
    final needed = arena<Uint32>();
    final returned = arena<Uint32>();
    // The first call only says how much room the list needs: "not enough" is
    // the expected answer, and success means there is nothing to list. What
    // tells it from a failure is the size, not the error code: with the app
    // busy, the Dart VM may clear the code before it is read (D22).
    final sized = EnumPrinters(flags, null, 4, null, 0, needed, returned);
    if (sized.value) return const <String>[];
    if (needed.value == 0) throw _notListed(sized.error);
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
    if (!listed.value) throw _notListed(listed.error);
    final infos = buffer.cast<PRINTER_INFO_4>();
    return [
      for (var i = 0; i < returned.value; i++)
        infos[i].pPrinterName.toDartString(),
    ];
  });

  static AppError _notListed(WIN32_ERROR error) => AppError.hardware(
    message: PrintingStrings.printersNotListed,
    code: 'enum-printers',
    context: 'Win32 error $error',
  );

  static void _send(String printerName, List<int> bytes) => using((arena) {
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
      StartPagePrinter(printer);
      final data = arena<Uint8>(bytes.length);
      data.asTypedList(bytes.length).setAll(0, bytes);
      final written = arena<Uint32>();
      final wrote = WritePrinter(printer, data, bytes.length, written);
      if (!wrote || written.value != bytes.length) {
        // Dropped, not ended: ending the document would send the printer the
        // half that was written, and the retry would print it again whole.
        AbortPrinter(printer);
        throw AppError.hardware(
          message: PrintingStrings.printerRefused,
          code: 'write-printer',
          context: '${written.value} of ${bytes.length} bytes',
        );
      }
      EndPagePrinter(printer);
      EndDocPrinter(printer);
    } finally {
      ClosePrinter(printer);
    }
  });

  /// BR-91: what the spooler knows about the printer, as a refusal she can
  /// act on — before the job, so it is not left in Windows' own queue. A
  /// printer whose state cannot be read is tried anyway.
  static void _refuseIfNotReady(PRINTER_HANDLE printer, Arena arena) {
    final needed = arena<Uint32>();
    GetPrinter(printer, 2, null, 0, needed);
    if (needed.value == 0) return;
    final buffer = arena<Uint8>(needed.value);
    if (!GetPrinter(printer, 2, buffer, needed.value, needed).value) return;
    final info = buffer.cast<PRINTER_INFO_2>().ref;
    final problem = WindowsPrinterStatus.problemOf(
      status: info.Status,
      attributes: info.Attributes,
    );
    if (problem == null) return;
    throw AppError.hardware(
      message: problem,
      code: 'printer-status',
      context:
          'status 0x${info.Status.toRadixString(16)}, '
          'attributes 0x${info.Attributes.toRadixString(16)}',
    );
  }
}
