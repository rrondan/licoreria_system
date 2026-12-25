import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/license/license_codec.dart';

import '../../support/license_fixtures.dart';

void main() {
  /// A text of the right shape around [payload], signed by nobody.
  String textWith(Object? payload) {
    final encoded = base64.encode(utf8.encode(json.encode(payload)));
    return 'LIC1:$encoded:${base64.encode(List.filled(64, 7))}';
  }

  const payload = {
    'pc': testPcCode,
    'issuedAt': 1796137200,
    'until': '2027-03-01',
  };

  test('BR-128: a license written should be read back the same', () async {
    final keys = await TestKeys.generate();
    final license = buildLicense();

    final read = LicenseCodec.read(await keys.issue(license));

    expect(read.license, license);
  });

  test('BR-128: the signature should be of the exact text before it', () async {
    // Arrange
    final keys = await TestKeys.generate();

    // Act
    final text = await keys.issue(buildLicense());

    // Assert
    final [prefix, encoded, signature] = text.split(':');
    expect(prefix, 'LIC1');
    expect(json.decode(utf8.decode(base64.decode(encoded))), {
      'pc': testPcCode,
      'issuedAt':
          DateTime(2026, 12, 1, 10).millisecondsSinceEpoch ~/
          Duration.millisecondsPerSecond,
      'until': '2027-03-01',
    });
    expect(
      await Ed25519().verify(
        utf8.encode('LIC1:$encoded'),
        signature: Signature(
          base64.decode(signature),
          publicKey: await keys.pair.extractPublicKey(),
        ),
      ),
      isTrue,
    );
  });

  test('BR-128: a payload of the right form should be read', () {
    final read = LicenseCodec.read(textWith(payload));

    expect(read.license.pc, testPcCode);
    expect(read.license.until, DateTime(2027, 3));
  });

  group('BR-128: a text that is not a whole license should be refused', () {
    final good = textWith(payload);
    final [_, encoded, signature] = good.split(':');
    final cases = {
      'empty': '',
      'any text': 'hola',
      'no prefix': '$encoded:$signature',
      'another prefix': 'LIC2:$encoded:$signature',
      'no signature': 'LIC1:$encoded',
      'a fourth part': '$good:$signature',
      'cut at the end': good.substring(0, good.length - 5),
      'a payload that is not Base64': 'LIC1:no es base64:$signature',
      'a payload that is not JSON':
          'LIC1:${base64.encode(utf8.encode('hola'))}:$signature',
      'a payload that is not UTF-8':
          'LIC1:${base64.encode([0xff, 0xfe])}:$signature',
      'a payload that is not an object': textWith([1, 2]),
      'a signature that is not Base64': 'LIC1:$encoded:***',
      'a signature of another length':
          'LIC1:$encoded:${base64.encode(List.filled(63, 7))}',
      'no PC': textWith({...payload}..remove('pc')),
      'a PC that is not a code': textWith({...payload, 'pc': 'tienda'}),
      'no issue time': textWith({...payload}..remove('issuedAt')),
      'an issue time in text': textWith({...payload, 'issuedAt': '1796137200'}),
      'an issue time no date can hold': textWith({
        ...payload,
        'issuedAt': 9007199254740991,
      }),
      'no last day': textWith({...payload}..remove('until')),
      'a last day that does not exist': textWith({
        ...payload,
        'until': '2026-02-30',
      }),
      'a last day written another way': textWith({
        ...payload,
        'until': '2027-3-1',
      }),
      'a last day with a time': textWith({
        ...payload,
        'until': '2027-03-01T00:00:00',
      }),
    };
    for (final MapEntry(key: name, value: text) in cases.entries) {
      test(name, () {
        expect(() => LicenseCodec.read(text), throwsFormatException);
      });
    }
  });
}
