import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/license/license_build.dart';
import 'package:licoreria_system/features/license/data/datasources/windows_pc_code_data_source.dart';
import 'package:licoreria_system/features/license/data/license_module.dart';

import '../../../support/license_fixtures.dart';

class _Module extends LicenseModule {}

void main() {
  LicenseBuild build({String pcCode = ''}) => LicenseBuild(
    isRelease: false,
    isDemo: false,
    testPcCode: pcCode,
    testPublicKey: '',
  );

  test('BR-128: the code given to the build should take the place of the '
      "PC's", () async {
    final reader = _Module().pcCode(build(pcCode: anotherPcCode));

    expect(await reader.read(), anotherPcCode);
  });

  test('ADR-0028: only Windows should read its registry', () async {
    final reader = _Module().pcCode(build());

    if (Platform.isWindows) {
      expect(reader, isA<WindowsPcCodeDataSource>());
    } else {
      expect(await reader.read(), testPcCode);
    }
  });
}
