import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/license/license_verifier.dart';

import '../../support/license_fixtures.dart';

void main() {
  late TestKeys first;
  late TestKeys second;
  late LicenseVerifier verifier;

  setUp(() async {
    first = await TestKeys.generate();
    second = await TestKeys.generate();
    verifier = LicenseVerifier(
      publicKeys: [first.publicKey, second.publicKey],
      pcCode: testPcCode,
    );
  });

  test(
    'BR-128: a license signed with any of the keys should be valid',
    () async {
      final license = buildLicense();

      for (final keys in [first, second]) {
        expect(
          await verifier.verify(await keys.issue(license)),
          LicenseReading.valid(license),
        );
      }
    },
  );

  test('BR-128: a license signed with another key should be refused', () async {
    final stranger = await TestKeys.generate();

    expect(
      await verifier.verify(await stranger.issue(buildLicense())),
      const LicenseReading.badSignature(),
    );
  });

  test('BR-128: with no key in the app, no license should be valid', () async {
    const noKeys = LicenseVerifier(publicKeys: [], pcCode: testPcCode);

    expect(
      await noKeys.verify(await first.issue(buildLicense())),
      const LicenseReading.badSignature(),
    );
  });

  test('BR-128: one character changed in what it says should be '
      'refused', () async {
    // Arrange
    final text = await first.issue(buildLicense());
    final [prefix, encoded, signature] = text.split(':');
    final said = utf8.decode(base64.decode(encoded));

    // Act — a year more, with the signature of the first.
    final longer = said.replaceFirst('2027-03-01', '2028-03-01');
    expect(longer, isNot(said));
    final forged = base64.encode(utf8.encode(longer));

    // Assert
    expect(
      await verifier.verify('$prefix:$forged:$signature'),
      const LicenseReading.badSignature(),
    );
  });

  test('BR-128: one character changed in the signature should be '
      'refused', () async {
    final text = await first.issue(buildLicense());
    final at = text.lastIndexOf(':') + 1;
    final changed = text[at] == 'A' ? 'B' : 'A';

    expect(
      await verifier.verify(text.replaceRange(at, at + 1, changed)),
      const LicenseReading.badSignature(),
    );
  });

  test('BR-128: a license of another PC should be refused, saying '
      'which', () async {
    expect(
      await verifier.verify(await first.issue(buildLicense(pc: anotherPcCode))),
      const LicenseReading.anotherPc(anotherPcCode),
    );
  });

  test('BR-128: what is not a license should be told apart from a bad '
      'signature', () async {
    expect(await verifier.verify('hola'), const LicenseReading.malformed());
  });
}
