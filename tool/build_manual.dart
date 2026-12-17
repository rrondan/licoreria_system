import 'dart:io';

import 'src/manual.dart';

/// Builds the user manual from `docs/manual/` into `build/manual/`: one HTML
/// with the images inside, and the A4 PDF that Chrome prints from it.
///
/// Run it with `fvm dart run tool/build_manual.dart`.
Future<void> main() async {
  const source = 'docs/manual';
  final files =
      Directory(source)
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.md'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  final pages = [
    for (final file in files)
      (
        name: file.uri.pathSegments.last.replaceFirst('.md', ''),
        markdown: file.readAsStringSync(),
      ),
  ];

  final output = Directory('build/manual')..createSync(recursive: true);
  final html = File.fromUri(output.absolute.uri.resolve('manual.html'))
    ..writeAsStringSync(
      manualHtml(pages, (path) => File('$source/$path').readAsBytesSync()),
    );
  stdout.writeln(html.path);

  final pdf = File.fromUri(output.absolute.uri.resolve('manual.pdf'));
  if (pdf.existsSync()) pdf.deleteSync();
  // A profile of its own, or an open Chrome takes the request and prints
  // nothing.
  final profile = Directory.systemTemp.createTempSync('manual');
  final result = await Process.run(_chrome(), [
    '--headless=new',
    '--user-data-dir=${profile.path}',
    '--no-first-run',
    '--no-pdf-header-footer',
    '--print-to-pdf=${pdf.path}',
    html.uri.toString(),
  ]);
  try {
    profile.deleteSync(recursive: true);
  } on FileSystemException {
    // Chrome can hold its profile for a moment; the system clears the folder.
  }
  if (!pdf.existsSync()) {
    stderr.writeln('Chrome wrote no PDF.\n${result.stderr}');
    exitCode = 1;
    return;
  }
  stdout.writeln(pdf.path);
}

String _chrome() {
  final env = Platform.environment;
  final paths = [
    for (final folder in ['ProgramFiles', 'ProgramFiles(x86)', 'LOCALAPPDATA'])
      if (env[folder] != null)
        '${env[folder]}/Google/Chrome/Application/chrome.exe',
    '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
  ];
  return paths.firstWhere(
    (path) => File(path).existsSync(),
    orElse: () => throw StateError('Chrome is not installed.'),
  );
}
