import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/backup/constants/backup_strings.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// When this PC last copied to a USB stick: the stick is not here to ask. An
/// **app preference**, like the printer's name (CLAUDE.md, prohibition 6): it
/// is about this PC, not about the business.
@lazySingleton
class BackupSettingsDataSource {
  const BackupSettingsDataSource(this._preferences);

  final SharedPreferencesAsync _preferences;

  static const String _lastUsbCopyKey = 'backup.last_usb_copy';

  Future<DateTime?> lastUsbCopyAt() => _guard(() async {
    final millis = await _preferences.getInt(_lastUsbCopyKey);
    return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
  }, message: BackupStrings.settingsNotRead);

  Future<void> saveLastUsbCopy(DateTime at) => _guard(
    () => _preferences.setInt(_lastUsbCopyKey, at.millisecondsSinceEpoch),
    message: BackupStrings.settingsNotSaved,
  );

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
