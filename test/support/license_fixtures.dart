import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:licoreria_system/core/license/license.dart';
import 'package:licoreria_system/core/license/license_codec.dart';

/// The code the tests and a build off Windows use. No real PC has it: none is
/// ever written here (CLAUDE.md, "Public repository").
const String testPcCode = 'TEST-TEST-TEST-TEST';

const String anotherPcCode = 'ABCD-EFGH-JKLM-NPQR';

/// A pair of keys made for one test and forgotten with it. **Never the real
/// ones**: those are only on the developer's PC (BR-128).
class TestKeys {
  const TestKeys._(this.pair, this.publicKey);

  static Future<TestKeys> generate() async {
    final pair = await Ed25519().newKeyPair();
    final public = await pair.extractPublicKey();
    return TestKeys._(pair, base64.encode(public.bytes));
  }

  final SimpleKeyPair pair;

  /// In Base64, as the app has the real ones.
  final String publicKey;

  Future<String> issue(License license) => LicenseCodec.write(license, pair);
}

/// For [testPcCode], issued on 2026-12-01 and until 2027-03-01, unless told.
License buildLicense({String? pc, DateTime? issuedAt, DateTime? until}) =>
    License(
      pc: pc ?? testPcCode,
      issuedAt: (issuedAt ?? DateTime(2026, 12, 1, 10)).toUtc(),
      until: until ?? DateTime(2027, 3),
    );
