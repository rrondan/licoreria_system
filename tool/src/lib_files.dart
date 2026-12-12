import 'dart:io';

/// The Dart files under `lib/`, relative to the repository, with forward
/// slashes.
List<String> libFiles() =>
    Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .map((file) => file.path.replaceAll(r'\', '/'))
        .where((path) => path.endsWith('.dart'))
        .toList()
      ..sort();

/// Generated files are not versioned, checked or measured
/// (ADR-0016, ADR-0018).
bool isGenerated(String path) =>
    path.endsWith('.g.dart') ||
    path.endsWith('.freezed.dart') ||
    path.endsWith('.gen.dart') ||
    path.endsWith('.config.dart');
