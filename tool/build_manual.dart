import 'dart:convert';
import 'dart:io';

import 'src/manual.dart';

/// Builds the user manual from `docs/manual/` into `build/manual/`: one HTML
/// with the images inside, and the A4 PDF that Chrome, or Edge on Windows, prints
/// from it. It prints twice: the index needs the sheet of each heading, known once it is printed.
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
  final html = File.fromUri(output.absolute.uri.resolve('manual.html'));
  final pdf = File.fromUri(output.absolute.uri.resolve('manual.pdf'));
  Future<Map<String, int>> build(Map<String, int> sheets) async {
    html.writeAsStringSync(
      manualHtml(
        pages,
        (path) => File('$source/$path').readAsBytesSync(),
        sheets: sheets,
      ),
    );
    await _print(html, pdf);
    return sheetsOfPdf(latin1.decode(pdf.readAsBytesSync()));
  }

  final sheets = await build(const {});
  final numbered = await build(sheets);
  if (sheets.isEmpty || sheets.toString() != numbered.toString()) {
    throw StateError('The index does not have the right sheets.');
  }
  stdout
    ..writeln(html.path)
    ..writeln(pdf.path);
}

Future<void> _print(File html, File pdf) async {
  if (pdf.existsSync()) pdf.deleteSync();
  // A profile of its own, or an open Chrome takes the request and prints
  // nothing.
  final profile = Directory.systemTemp.createTempSync('manual');
  final result = await Process.run(_browser(), [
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
    throw StateError('The browser wrote no PDF.\n${result.stderr}');
  }
}

/// Chrome, or the Edge that Windows brings: both print the same way.
String _browser() {
  final env = Platform.environment;
  final paths = [
    for (final program in [
      'Google/Chrome/Application/chrome.exe',
      'Microsoft/Edge/Application/msedge.exe',
    ])
      for (final folder in [
        'ProgramFiles',
        'ProgramFiles(x86)',
        'LOCALAPPDATA',
      ])
        if (env[folder] != null) '${env[folder]}/$program',
    '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
  ];
  return paths.firstWhere(
    (path) => File(path).existsSync(),
    orElse: () => throw StateError('Neither Chrome nor Edge is installed.'),
  );
}
