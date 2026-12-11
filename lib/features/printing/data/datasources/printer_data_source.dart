/// Where receipt bytes go — ADR-0028. Two implementations: the Windows
/// spooler, written raw, and a file for every other case. The container
/// picks one by platform.
///
/// Each failure is thrown as an `AppError` whose message she can act on —
/// "Sin papel", "Impresora apagada" (BR-91) — never a Win32 error code.
abstract interface class PrinterDataSource {
  /// The printers this one can send to, by name.
  Future<List<String>> installedPrinters();

  /// Sends [bytes] to [printerName], raw, opening and closing the printer
  /// for this one job (ADR-0028: a handle left open dies with the USB).
  Future<void> send(String printerName, List<int> bytes);
}
