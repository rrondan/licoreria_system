import 'dart:io';

import 'src/architecture_checker.dart';
import 'src/lib_files.dart';

/// Fails when a file under `lib/` breaks an architecture rule (ADR-0019).
///
/// Run it with `fvm dart run tool/check_architecture.dart`.
void main() {
  final files = libFiles().where((path) => !isGenerated(path)).toList();
  final violations = [
    for (final path in files)
      ...checkArchitecture(path, File(path).readAsStringSync()),
  ];

  violations.forEach(stderr.writeln);
  stdout.writeln(
    'Architecture: ${files.length} files, ${violations.length} violations.',
  );
  if (violations.isNotEmpty) exitCode = 1;
}
