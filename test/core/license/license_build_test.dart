import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/license/license_build.dart';
import 'package:licoreria_system/core/license/license_public_keys.dart';

import '../../support/license_fixtures.dart';

void main() {
  LicenseBuild build({
    required bool isRelease,
    bool isDemo = false,
    String pcCode = '',
    String publicKey = '',
  }) => LicenseBuild(
    isRelease: isRelease,
    isDemo: isDemo,
    testPcCode: pcCode,
    testPublicKey: publicKey,
  );

  test('BR-128: only a demo that is not a release should need no license', () {
    expect(build(isRelease: false, isDemo: true).needsLicense, isFalse);
    expect(build(isRelease: false).needsLicense, isTrue);
    expect(build(isRelease: true, isDemo: true).needsLicense, isTrue);
    expect(build(isRelease: true).needsLicense, isTrue);
  });

  test('BR-128: a release should ignore the code and the key of the tests', () {
    final release = build(
      isRelease: true,
      isDemo: true,
      pcCode: testPcCode,
      publicKey: 'a key',
    );

    expect(release.pcCode, isNull);
    expect(release.publicKeys, licensePublicKeys);
  });

  test('BR-128: any other build should take them, each on its own', () {
    final withCode = build(isRelease: false, pcCode: testPcCode);
    expect(withCode.pcCode, testPcCode);
    expect(withCode.publicKeys, licensePublicKeys);

    final withKey = build(isRelease: false, publicKey: 'a key');
    expect(withKey.pcCode, isNull);
    expect(withKey.publicKeys, ['a key']);
  });

  test('a test run should be neither a demo nor a release', () {
    expect(LicenseBuild.current.isRelease, isFalse);
    expect(LicenseBuild.current.needsLicense, isTrue);
  });
}
