import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/core/license/license.dart';
import 'package:licoreria_system/core/license/license_codec.dart';

part 'license_verifier.freezed.dart';

/// What a text turned out to be — BR-128. In the order it is checked.
@freezed
sealed class LicenseReading with _$LicenseReading {
  /// Not a whole license: half a message, or another text.
  const factory LicenseReading.malformed() = LicenseMalformed;

  /// The developer did not sign it, or somebody changed it afterwards.
  const factory LicenseReading.badSignature() = LicenseBadSignature;

  /// A good one, of the PC with code [pc].
  const factory LicenseReading.anotherPc(String pc) = LicenseOfAnotherPc;

  /// This PC's. It may have expired: that depends on the day.
  const factory LicenseReading.valid(License license) = LicenseValid;
}

/// Tells whether a text is a license of this PC — BR-128, ADR-0043.
///
/// The keys come in, so that no test needs the real ones.
class LicenseVerifier {
  const LicenseVerifier({required this.publicKeys, required this.pcCode});

  /// Ed25519, in Base64. A license of **any** of them is good: after a key is
  /// lost, the licenses of the old one keep working.
  final List<String> publicKeys;

  final String pcCode;

  Future<LicenseReading> verify(String text) async {
    final SignedLicense signed;
    try {
      signed = LicenseCodec.read(text);
    } on FormatException {
      return const LicenseReading.malformed();
    }
    if (!await _isSignedByAny(signed)) {
      return const LicenseReading.badSignature();
    }
    final license = signed.license;
    return license.pc == pcCode
        ? LicenseReading.valid(license)
        : LicenseReading.anotherPc(license.pc);
  }

  Future<bool> _isSignedByAny(SignedLicense signed) async {
    for (final key in publicKeys) {
      final isSigned = await Ed25519().verify(
        signed.signed,
        signature: Signature(
          signed.signature,
          publicKey: SimplePublicKey(
            base64.decode(key),
            type: KeyPairType.ed25519,
          ),
        ),
      );
      if (isSigned) return true;
    }
    return false;
  }
}
