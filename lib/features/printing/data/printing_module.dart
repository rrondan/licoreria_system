import 'dart:io';

import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/database/database_location.dart';
import 'package:licoreria_system/core/database/seeds/demo_seed.dart';
import 'package:licoreria_system/features/printing/data/datasources/combined_printer_data_source.dart';
import 'package:licoreria_system/features/printing/data/datasources/file_printer_data_source.dart';
import 'package:licoreria_system/features/printing/data/datasources/printer_data_source.dart';
import 'package:licoreria_system/features/printing/data/datasources/windows_printer_data_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// `--dart-define=SEED=demo`, as `database_opener.dart` reads it.
const bool _demo = String.fromEnvironment('SEED') == DemoSeed.flagValue;

/// Where the printer is chosen — ADR-0028: the Windows spooler on Windows,
/// the file printer anywhere else. The demo build on Windows offers both, so
/// a walkthrough prints without the store's printer (2026-12-27).
///
/// No constants in here: injectable registers every member of a module, a
/// `static const` included.
@module
abstract class PrintingModule {
  @preResolve
  @lazySingleton
  Future<PrinterDataSource> printer() async {
    if (Platform.isWindows && !_demo) return const WindowsPrinterDataSource();
    final root = await DatabaseLocation.resolveDirectory();
    final file = FilePrinterDataSource(
      Directory(
        '${root.path}${Platform.pathSeparator}'
        '${FilePrinterDataSource.folderName}',
      ),
    );
    return Platform.isWindows
        ? CombinedPrinterDataSource(const WindowsPrinterDataSource(), file)
        : file;
  }

  @lazySingleton
  SharedPreferencesAsync get preferences => SharedPreferencesAsync();
}
