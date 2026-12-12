import 'lib_files.dart';

/// Summarises an lcov report as Markdown (ADR-0018, rules 1, 2 and 6).
///
/// Only generated files are excluded. The files in [libFiles] that no test
/// loads are missing from lcov, so they are listed apart instead of silently
/// raising the figure.
String coverageReport(String lcov, Iterable<String> libFiles) {
  final hitByFile = <String, int>{};
  final foundByFile = <String, int>{};
  var file = '';
  for (final line in lcov.split('\n').map((line) => line.trim())) {
    if (line.startsWith('SF:')) {
      file = line.substring(3).replaceAll(r'\', '/');
    } else if (line.startsWith('LH:')) {
      hitByFile[file] = int.parse(line.substring(3));
    } else if (line.startsWith('LF:')) {
      foundByFile[file] = int.parse(line.substring(3));
    }
  }

  final files = foundByFile.keys.where((path) => !isGenerated(path)).toList()
    ..sort();
  final hit = files.fold(0, (sum, path) => sum + (hitByFile[path] ?? 0));
  final found = files.fold(0, (sum, path) => sum + foundByFile[path]!);
  final notLoaded =
      libFiles
          .where((path) => !isGenerated(path) && !foundByFile.containsKey(path))
          .toList()
        ..sort();

  return [
    '## Coverage: ${_percent(hit, found)} ($hit of $found lines)',
    '',
    '| File | Covered |',
    '|---|---|',
    for (final path in files)
      '| `$path` | ${_percent(hitByFile[path] ?? 0, foundByFile[path]!)} |',
    if (notLoaded.isNotEmpty) ...[
      '',
      'Not in the report (no test loads them, or they have no code to run):',
      '',
      for (final path in notLoaded) '- `$path`',
    ],
    '',
  ].join('\n');
}

String _percent(int hit, int found) =>
    found == 0 ? '—' : '${(100 * hit / found).toStringAsFixed(1)} %';
