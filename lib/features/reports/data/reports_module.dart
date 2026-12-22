import 'dart:io';

import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/database/database_location.dart';
import 'package:licoreria_system/features/reports/data/datasources/report_files_data_source.dart';

/// Where the exported reports go: next to the database (ADR-0031).
@module
abstract class ReportsModule {
  /// Only names the folder: the first export creates it.
  @preResolve
  @lazySingleton
  Future<ReportFilesDataSource> files() async {
    final root = await DatabaseLocation.resolveDirectory();
    return ReportFilesDataSource(
      Directory(
        '${root.path}${Platform.pathSeparator}'
        '${DatabaseLocation.reportsFolderName}',
      ),
    );
  }
}
