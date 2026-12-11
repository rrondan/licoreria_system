import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Which printer the receipts go to — an **app preference**, so it lives in
/// `shared_preferences` and not in the database (CLAUDE.md, prohibition 6):
/// it describes this PC, not the business, and nothing syncs it.
@lazySingleton
class PrinterSettingsDataSource {
  const PrinterSettingsDataSource(this._preferences);

  final SharedPreferencesAsync _preferences;

  static const String _printerKey = 'printing.receipt_printer';

  /// The selected printer's name, or `null` until one is picked.
  Future<String?> selectedPrinter() => _guard(
    () => _preferences.getString(_printerKey),
    message: PrintingStrings.printerNotSelected,
  );

  /// The selected printer's name, refused when there is none: a receipt with
  /// nowhere to go waits in the queue (BR-90).
  Future<String> requireSelectedPrinter() async {
    final name = await selectedPrinter();
    if (name == null || name.isEmpty) {
      throw const AppError.hardware(
        message: PrintingStrings.printerNotSelected,
        code: 'no-printer',
        context: null,
      );
    }
    return name;
  }

  Future<void> selectPrinter(String name) => _guard(
    () => _preferences.setString(_printerKey, name),
    message: PrintingStrings.settingsNotSaved,
  );

  /// The plugin's failures as an `AppError` — the one place they become one,
  /// as `BaseLocalDataSource` is for the database.
  static Future<T> _guard<T>(
    Future<T> Function() operation, {
    required String message,
  }) async {
    try {
      return await operation();
    } catch (exception) {
      throw AppError.persistence(
        message: message,
        code: 'preferences',
        context: '$exception',
      );
    }
  }
}
