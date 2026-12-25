import 'dart:io';

import 'src/license_tool.dart';

/// The developer's side of the license of each PC (BR-128, ADR-0043): creates
/// the pair of keys, and issues licenses with it.
///
/// Run it with `fvm dart run tool/license.dart`, which says how it is used.
Future<void> main(List<String> arguments) async {
  final home =
      Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
  if (home == null) throw StateError("The user's folder is not known.");
  exitCode = await LicenseTool(
    home: Directory(home),
    now: DateTime.now,
    say: stdout.writeln,
  ).run(arguments);
}
