import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/license/license_codec.dart';
import 'package:licoreria_system/core/license/license_days.dart';
import 'package:licoreria_system/features/license/constants/license_strings.dart';
import 'package:licoreria_system/features/license/domain/entities/stored_license.dart';
import 'package:path_provider/path_provider.dart';

/// `license.txt`, in the folder of this PC's settings — BR-128, ADR-0043.
///
/// The license is its first line, and the days it was used on the ones after
/// it: the last day left behind, and then the ones noted.
///
/// **Not `shared_preferences`**: on Windows it swallows a write that fails and
/// keeps the value in memory, so the license would look loaded until the next
/// start. Here a write goes to another name first, and what has the right name
/// is always whole.
class LicenseFileDataSource {
  const LicenseFileDataSource(this._folder);

  /// Asked for each time it is used, not when the app starts: a folder that
  /// Windows does not give must not keep the app from opening.
  final Future<Directory> Function() _folder;

  static const String _name = 'license.txt';
  static const String _temporaryName = 'license.tmp';

  /// The last day left behind, and the two that can be noted.
  static const int _mostDays = 3;

  /// `null` when none was ever loaded. What is not text is read all the same:
  /// it is not a license, which is not the same as a file that cannot be read.
  Future<StoredLicense?> read() => _guard(LicenseStrings.notRead, () async {
    final file = File(_in(await _folder(), _name));
    final List<int> bytes;
    try {
      bytes = await file.readAsBytes();
    } on PathNotFoundException {
      return null;
    }
    final lines = const LineSplitter().convert(
      utf8.decode(bytes, allowMalformed: true),
    );
    return StoredLicense(
      text: lines.firstOrNull ?? '',
      days: _daysOf(lines.skip(1)),
    );
  });

  Future<void> write(StoredLicense license) =>
      _guard(LicenseStrings.notSaved, () async {
        final folder = await _folder();
        await folder.create(recursive: true);
        final temporary = File(_in(folder, _temporaryName));
        final days = license.days;
        try {
          await temporary.writeAsString(
            [
              license.text,
              if (days != null)
                for (final day in [days.leftBehind, ...days.noted])
                  LicenseCodec.formatDay(day),
              '',
            ].join('\n'),
            flush: true,
          );
          await temporary.rename(_in(folder, _name));
        } on FileSystemException {
          if (temporary.existsSync()) temporary.deleteSync();
          rethrow;
        }
      });

  /// `null` for anything but what [write] writes: days in order, one at least.
  static LicenseDays? _daysOf(Iterable<String> lines) {
    if (lines.isEmpty || lines.length > _mostDays) return null;
    final List<DateTime> days;
    try {
      days = lines.map(LicenseCodec.parseDay).toList();
    } on FormatException {
      return null;
    }
    for (var index = 1; index < days.length; index++) {
      if (!days[index].isAfter(days[index - 1])) return null;
    }
    return LicenseDays(leftBehind: days.first, noted: days.sublist(1));
  }

  static Future<T> _guard<T>(
    String message,
    Future<T> Function() operation,
  ) async {
    try {
      return await operation();
    } on FileSystemException catch (exception) {
      throw _failure(
        message,
        code: '${exception.osError?.errorCode}',
        exception: exception,
      );
    } on PlatformException catch (exception) {
      throw _failure(message, code: exception.code, exception: exception);
    } on MissingPlatformDirectoryException catch (exception) {
      throw _failure(message, code: 'no-folder', exception: exception);
    }
  }

  static AppError _failure(
    String message, {
    required String code,
    required Exception exception,
  }) =>
      AppError.persistence(message: message, code: code, context: '$exception');

  static String _in(Directory folder, String name) =>
      '${folder.path}${Platform.pathSeparator}$name';
}
