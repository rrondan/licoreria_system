import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/license/pc_code.dart';
import 'package:licoreria_system/features/license/constants/license_strings.dart';
import 'package:licoreria_system/features/license/data/datasources/windows_pc_code_data_source.dart';

/// The real registry, of whatever PC runs the tests. **No failure here may
/// print its code**, so nothing is compared with it by an `expect` that would.
void main() {
  test('BR-128: a PC should have a code, the same each time', () async {
    const dataSource = WindowsPcCodeDataSource();

    final code = await dataSource.read();
    final again = await dataSource.read();

    expect(PcCode.isValid(code), isTrue);
    expect(code == again, isTrue);
  }, skip: !Platform.isWindows);

  test('BR-128: what the registry does not have should be a failure that '
      'says so', () async {
    const dataSource = WindowsPcCodeDataSource(valueName: 'NoSuchValue');

    await expectLater(
      dataSource.read(),
      throwsA(
        isA<PersistenceError>()
            .having((e) => e.message, 'message', LicenseStrings.codeNotRead)
            // ERROR_FILE_NOT_FOUND.
            .having((e) => e.code, 'code', '2')
            .having((e) => e.context, 'context', 'RegGetValue'),
      ),
    );
  }, skip: !Platform.isWindows);

  test('BR-128: another type of value should not be read, and the failure '
      'should not carry it', () async {
    // `InstallTime` of Windows is a number, not a text.
    const dataSource = WindowsPcCodeDataSource(
      subKey: r'SOFTWARE\Microsoft\Windows NT\CurrentVersion',
      valueName: 'InstallTime',
    );

    await expectLater(
      dataSource.read(),
      throwsA(
        isA<PersistenceError>()
            // ERROR_UNSUPPORTED_TYPE.
            .having((e) => e.code, 'code', '1630')
            .having((e) => e.context, 'context', 'RegGetValue'),
      ),
    );
  }, skip: !Platform.isWindows);
}
