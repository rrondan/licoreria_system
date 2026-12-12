import 'dart:io';

import 'src/coverage_report.dart';
import 'src/lib_files.dart';

/// Prints the coverage of the last `flutter test --coverage` as Markdown.
///
/// Run it with `fvm dart run tool/coverage_report.dart`.
void main() => stdout.write(
  coverageReport(File('coverage/lcov.info').readAsStringSync(), libFiles()),
);
