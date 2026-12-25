import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/license/license_public_keys.dart';

void main() {
  // With none, no license is good and no store can sell. It fails until the
  // developer's own is in the source: only they create it, with
  // `tool/license.dart keys`, and never here to make this pass.
  test('BR-128: there should be a public key of the developer, and each '
      'should be one of Ed25519', () {
    expect(licensePublicKeys, isNotEmpty);
    for (final key in licensePublicKeys) {
      expect(base64Decode(key), hasLength(32));
    }
  });
}
