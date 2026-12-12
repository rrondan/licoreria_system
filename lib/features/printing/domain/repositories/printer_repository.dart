import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';

/// The receipt printer — ADR-0028. On Windows it is the spooler, written raw;
/// anywhere else, and in tests, a file. The choice is the container's.
abstract interface class PrinterRepository {
  /// The printers installed in Windows, by name (F10 step 2).
  Future<Result<List<String>, AppError>> installedPrinters();

  /// The printer receipts go to, or `null` until an administrator picks one.
  /// An app preference, not domain data (CLAUDE.md, prohibition 6).
  Future<Result<String?, AppError>> selectedPrinter();

  Future<Result<void, AppError>> selectPrinter(String name);

  /// Sends [bytes] to the selected printer, raw. Refused with a message she
  /// can act on when none is selected, or the printer reports a problem
  /// (BR-91).
  Future<Result<void, AppError>> send(List<int> bytes);

  /// Prints a test receipt on the selected printer, now, outside the queue —
  /// F10 step 3: she sees at once whether it works.
  Future<Result<void, AppError>> printTestPage();
}
