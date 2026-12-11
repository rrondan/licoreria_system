import 'dart:io';

import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:licoreria_system/features/printing/data/datasources/printer_data_source.dart';
import 'package:meta/meta.dart';

/// The `FakePrinter` of ADR-0028: it writes each print to a file in
/// a folder, so the whole sale flow runs, and is tested, with no printer
/// and on any platform.
///
/// Each print is two files: the raw bytes (`.bin`) the printer would get, and
/// a readable copy (`.txt`) with the control codes taken out, so a receipt can
/// be read before the store's printer is at hand (2026-12-27).
class FilePrinterDataSource implements PrinterDataSource {
  FilePrinterDataSource(this._directory, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final Directory _directory;
  final DateTime Function() _now;

  /// `Documents\LicoreriaSystem\tickets\`, next to `backups\` and `logs\`:
  /// visible on purpose, like the rest of that folder (ADR-0031).
  static const String folderName = 'tickets';

  /// The one printer it offers.
  static const String printerName = PrintingStrings.filePrinterName;

  @override
  Future<List<String>> installedPrinters() async => const [printerName];

  @override
  Future<void> send(String name, List<int> bytes) async {
    if (name != printerName) {
      throw AppError.hardware(
        message: PrintingStrings.printerNotFound,
        code: 'printer-not-found',
        context: name,
      );
    }
    try {
      await _directory.create(recursive: true);
      final stamp = _now().toIso8601String().replaceAll(RegExp('[^0-9]'), '');
      final base = '${_directory.path}${Platform.pathSeparator}ticket-$stamp';
      await File('$base.bin').writeAsBytes(bytes, flush: true);
      await File('$base.txt').writeAsString(readable(bytes), flush: true);
    } on FileSystemException catch (exception) {
      throw AppError.hardware(
        message: PrintingStrings.fileNotWritten,
        code: 'file-printer',
        context: exception.message,
      );
    }
  }

  /// [bytes] as the text they print: the ESC/POS commands dropped, the
  /// printable characters and the line feeds kept.
  @visibleForTesting
  static String readable(List<int> bytes) {
    final out = StringBuffer();
    var i = 0;
    while (i < bytes.length) {
      final byte = bytes[i];
      i += switch (byte) {
        // ESC: `@` takes no argument, `d` `a` `E` `M` `t` one, `p` three.
        0x1B when i + 1 < bytes.length => switch (bytes[i + 1]) {
          0x40 => 2,
          0x70 => 5,
          _ => 3,
        },
        // GS `!` and `V` take one argument.
        0x1D => 3,
        _ => 1,
      };
      if (byte == 0x0A) {
        out.write('\n');
      } else if (byte >= 0x20 && byte < 0x7F) {
        out.writeCharCode(byte);
      }
    }
    return out.toString();
  }
}
