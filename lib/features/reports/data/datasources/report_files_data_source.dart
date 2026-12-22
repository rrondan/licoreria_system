import 'dart:convert';
import 'dart:io';

import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/disk_full.dart';
import 'package:licoreria_system/features/reports/constants/reports_strings.dart';
import 'package:licoreria_system/features/reports/data/renderers/report_csv_renderer.dart';

/// The folder of the exported reports, next to the database (ADR-0031). The
/// first export creates it.
///
/// A file is written under another name and only then takes the place of the
/// earlier one, as the backup's copies do: what has the right name is always
/// whole.
class ReportFilesDataSource {
  ReportFilesDataSource(this.directory);

  final Directory directory;

  static const String _temporaryName = 'exporting.tmp';

  /// The export that is running, or the last one. They share the temporary
  /// name, and leaving the screen does not stop one.
  Future<void> _running = Future.value();

  /// Writes [files] in order. It stops at the first that cannot be saved, whose
  /// name the error says; the ones before it stay.
  Future<void> write(List<ReportFile> files) {
    final export = _running.then((_) async {
      for (final file in files) {
        await _replace(file);
      }
    });
    // Whoever asked for it hears of the failure; the next export does not.
    _running = export.then((_) {}, onError: (Object _) {});
    return export;
  }

  Future<void> _replace(ReportFile file) async {
    final temporary = File(_pathOf(_temporaryName));
    try {
      await directory.create(recursive: true);
      await temporary.writeAsBytes(utf8.encode(file.content), flush: true);
      await temporary.rename(_pathOf(file.name));
    } on FileSystemException catch (exception) {
      throw _discarding(
        temporary,
        AppError.persistence(
          message: exception.isDiskFull
              ? AppStrings.persistenceDiskFull
              : AppStrings.replace(ReportsStrings.exportFailed, {
                  'file': file.name,
                }),
          code: '${exception.osError?.errorCode}',
          context: '$exception',
        ),
      );
    }
  }

  /// Deletes half a file, which may be what filled the disk, and answers
  /// [error]. If it cannot be deleted either, [error] takes that to the log:
  /// the next export writes over it.
  static AppError _discarding(File temporary, AppError error) {
    try {
      if (temporary.existsSync()) temporary.deleteSync();
      return error;
    } on FileSystemException catch (exception) {
      return error.copyWith(context: '${error.context}; $exception');
    }
  }

  String _pathOf(String name) =>
      '${directory.path}${Platform.pathSeparator}$name';
}
