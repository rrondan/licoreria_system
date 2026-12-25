import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/license/license_days.dart';
import 'package:licoreria_system/features/license/constants/license_strings.dart';
import 'package:licoreria_system/features/license/data/datasources/license_file_data_source.dart';
import 'package:licoreria_system/features/license/domain/entities/stored_license.dart';

void main() {
  late Directory folder;
  late LicenseFileDataSource dataSource;

  File file() => File('${folder.path}/license.txt');

  List<String> namesInFolder() => [
    for (final entry in folder.listSync())
      entry.uri.pathSegments.lastWhere((segment) => segment.isNotEmpty),
  ];

  StoredLicense stored(String text, {List<DateTime> noted = const []}) =>
      StoredLicense(
        text: text,
        days: LicenseDays(leftBehind: DateTime(2026, 12, 9), noted: noted),
      );

  Matcher throwsWith(String message) => throwsA(
    isA<PersistenceError>().having((e) => e.message, 'message', message),
  );

  setUp(() {
    folder = Directory.systemTemp.createTempSync('license ñ ');
    addTearDown(() => folder.deleteSync(recursive: true));
    dataSource = LicenseFileDataSource(() async => folder);
  });

  test('BR-128: should read back what it wrote, days included', () async {
    for (final noted in [
      <DateTime>[],
      [DateTime(2026, 12, 10)],
      [DateTime(2026, 12, 10), DateTime(2026, 12, 12)],
    ]) {
      final license = stored('LIC1:a:b', noted: noted);

      await dataSource.write(license);

      expect(await dataSource.read(), license);
    }
    expect(namesInFolder(), ['license.txt']);
  });

  test('BR-128: with no file there should be no license', () async {
    expect(await dataSource.read(), isNull);

    final missing = Directory('${folder.path}/missing');
    expect(await LicenseFileDataSource(() async => missing).read(), isNull);
  });

  test('BR-128: should create the folder of the settings if it is not '
      'there', () async {
    final missing = Directory('${folder.path}/missing');
    final inMissing = LicenseFileDataSource(() async => missing);

    await inMissing.write(stored('LIC1:a:b'));

    expect(await inMissing.read(), stored('LIC1:a:b'));
  });

  test(
    'BR-128: damaged days should not take a good license with them',
    () async {
      for (final days in [
        '',
        '2026-12-09\nayer\n',
        '2026-02-30\n',
        '2026-12-09\n2026-12-08\n',
        '2026-12-09\n2026-12-10\n2026-12-11\n2026-12-12\n',
      ]) {
        file().writeAsStringSync('LIC1:a:b\n$days');

        expect(
          await dataSource.read(),
          const StoredLicense(text: 'LIC1:a:b', days: null),
          reason: days,
        );
      }
    },
  );

  test('BR-128: what is not text should be read as something that is no '
      'license', () async {
    file().writeAsBytesSync([0xff, 0xfe, 0x00, 0x80]);

    expect((await dataSource.read())?.days, isNull);
    expect((await dataSource.read())?.text, isNot(startsWith('LIC1')));
  });

  test('BR-128: a write that fails should leave the old one as it was, and '
      'nothing behind', () async {
    // Arrange — a folder has the name of the temporary file.
    await dataSource.write(stored('LIC1:old:b'));
    final obstacle = Directory('${folder.path}/license.tmp')..createSync();

    // Act
    await expectLater(
      dataSource.write(stored('LIC1:new:b')),
      throwsWith(LicenseStrings.notSaved),
    );

    // Assert
    expect(await dataSource.read(), stored('LIC1:old:b'));
    obstacle.deleteSync();

    // And one that fails at the last step: the name is taken by a folder.
    file().deleteSync();
    Directory('${file().path}/inside').createSync(recursive: true);
    await expectLater(
      dataSource.write(stored('LIC1:new:b')),
      throwsWith(LicenseStrings.notSaved),
    );
    expect(namesInFolder(), ['license.txt']);
  });

  test('BR-128: a file that cannot be read should be a failure, not "no '
      'license"', () async {
    Directory(file().path).createSync();

    await expectLater(dataSource.read(), throwsWith(LicenseStrings.notRead));
  });

  test('BR-128: a folder that Windows does not give should be a failure when '
      'it is used', () async {
    final lost = LicenseFileDataSource(
      () async => throw PlatformException(code: 'no folder'),
    );

    await expectLater(lost.read(), throwsWith(LicenseStrings.notRead));
    await expectLater(
      lost.write(stored('LIC1:a:b')),
      throwsWith(LicenseStrings.notSaved),
    );
  });
}
