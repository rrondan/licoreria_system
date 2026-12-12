import 'package:licoreria_system/features/printing/data/datasources/file_printer_data_source.dart';
import 'package:licoreria_system/features/printing/data/datasources/printer_data_source.dart';

/// Windows' printers and the file printer side by side — the demo build on
/// Windows (`--dart-define=SEED=demo`), so a walkthrough can print with no
/// printer attached and still list the real ones.
class CombinedPrinterDataSource implements PrinterDataSource {
  const CombinedPrinterDataSource(this._windows, this._file);

  final PrinterDataSource _windows;
  final FilePrinterDataSource _file;

  @override
  Future<List<String>> installedPrinters() async => [
    ...await _file.installedPrinters(),
    ...await _windows.installedPrinters(),
  ];

  @override
  Future<void> send(String printerName, List<int> bytes) =>
      printerName == FilePrinterDataSource.printerName
      ? _file.send(printerName, bytes)
      : _windows.send(printerName, bytes);
}
