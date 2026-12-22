import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/reports/data/datasources/report_files_data_source.dart';
import 'package:licoreria_system/features/reports/data/renderers/report_csv_renderer.dart';
import 'package:mocktail/mocktail.dart';

class _MockFile extends Mock implements File {}

/// Every file that is written directly fails with [code]; the rest of the disk
/// is the real one.
final class _FailingDisk extends IOOverrides {
  _FailingDisk(this.code, {required this.isTemporary});

  final int code;
  final bool Function(String path) isTemporary;

  @override
  File createFile(String path) {
    final real = super.createFile(path);
    if (!isTemporary(path)) return real;
    final file = _MockFile();
    when(() => file.path).thenReturn(path);
    when(file.existsSync).thenAnswer((_) => real.existsSync());
    when(file.deleteSync).thenAnswer((_) => real.deleteSync());
    when(() => file.writeAsBytes(any(), flush: any(named: 'flush')))
        .thenAnswer((call) async {
          // Half of it got there.
          await real.writeAsBytes(const [1, 2, 3]);
          throw FileSystemException('', path, OSError('', code));
        });
    return file;
  }
}

/// The CSV files of the reports, on a real folder.
void main() {
  late Directory root;
  late ReportFilesDataSource files;

  setUp(() {
    root = Directory.systemTemp.createTempSync('reportes ñ ');
    files = ReportFilesDataSource(
      Directory('${root.path}${Platform.pathSeparator}reports'),
    );
  });

  tearDown(() => root.deleteSync(recursive: true));

  final nine = <ReportFile>[
    for (var i = 1; i <= 9; i++)
      (name: 'tabla-$i.csv', content: '\uFEFFAño;$i\r\n'),
  ];

  Map<String, String> onDisk() => {
    for (final entry in files.directory.listSync().whereType<File>())
      entry.path.split(Platform.pathSeparator).last: entry.readAsStringSync(),
  };

  Matcher failsSaying(String message) => throwsA(
    isA<PersistenceError>().having((e) => e.message, 'message', message),
  );

  String notSaved(String file) =>
      'No se pudo guardar $file. Ciérralo si está abierto y vuelve a '
      'intentarlo.';

  test('should create the folder, write each file and leave nothing '
      'else', () async {
    expect(files.directory.existsSync(), isFalse);

    await files.write(nine);

    expect(files.directory.listSync(), hasLength(9));
    // `readAsStringSync` drops the byte-order mark.
    expect(onDisk()['tabla-3.csv'], endsWith('Año;3\r\n'));
    expect(
      File('${files.directory.path}/tabla-3.csv').readAsBytesSync().take(3),
      [0xEF, 0xBB, 0xBF],
    );
  });

  test('should replace a file whole, also by a shorter one', () async {
    await files.write([(name: 'a.csv', content: 'un texto mucho más largo')]);

    await files.write([(name: 'a.csv', content: 'corto')]);

    expect(onDisk(), {'a.csv': 'corto'});
  });

  test('should name the file that could not be saved, keep the ones before it '
      'and write none after', () async {
    final obstacle = Directory('${files.directory.path}/tabla-3.csv')
      ..createSync(recursive: true);

    await expectLater(files.write(nine), failsSaying(notSaved('tabla-3.csv')));

    expect(onDisk().keys, unorderedEquals(['tabla-1.csv', 'tabla-2.csv']));

    obstacle.deleteSync();
    await files.write(nine);

    expect(onDisk(), hasLength(9));
  });

  for (final (code, message) in [
    (112, AppStrings.persistenceDiskFull),
    (39, AppStrings.persistenceDiskFull),
    (28, AppStrings.persistenceDiskFull),
    (5, notSaved('a.csv')),
    (32, notSaved('a.csv')),
  ]) {
    test('should leave the file of before as it was when writing fails with '
        '$code, and say why', () async {
      await files.write([(name: 'a.csv', content: 'antes')]);

      await IOOverrides.runWithIOOverrides(
        () => expectLater(
          files.write([(name: 'a.csv', content: 'después')]),
          failsSaying(message),
        ),
        _FailingDisk(code, isTemporary: (path) => !path.endsWith('.csv')),
      );

      expect(onDisk(), {'a.csv': 'antes'});
    });
  }

  test('should write two exports one after the other', () async {
    await Future.wait([
      files.write(nine),
      files.write([
        for (final file in nine) (name: file.name, content: 'segundo'),
      ]),
    ]);

    expect(onDisk().values, everyElement('segundo'));
    expect(files.directory.listSync(), hasLength(9));
  });

  test('should write again after an export that failed', () async {
    final obstacle = Directory('${files.directory.path}/a.csv')
      ..createSync(recursive: true);
    await expectLater(
      files.write([(name: 'a.csv', content: 'x')]),
      failsSaying(notSaved('a.csv')),
    );
    obstacle.deleteSync();

    await files.write([(name: 'a.csv', content: 'x')]);

    expect(onDisk(), {'a.csv': 'x'});
  });
}
