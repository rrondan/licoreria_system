import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:licoreria_system/core/license/license.dart';
import 'package:licoreria_system/core/license/pc_code.dart';

/// A license as its text says it, before anyone knows who signed it.
typedef SignedLicense = ({
  License license,

  /// The bytes the signature is of.
  List<int> signed,
  List<int> signature,
});

/// The text of a license, `LIC1:<payload>:<signature>` — BR-128, ADR-0043.
///
/// The payload is the Base64 of a JSON object, and the signature the one of
/// everything before it, as it is in the text: nothing has to be written again
/// in the same way to check it.
///
/// The app and `tool/license.dart` share it, so they cannot disagree.
abstract final class LicenseCodec {
  static const String _prefix = 'LIC1';
  static const int _signatureLength = 64;
  static final RegExp _day = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// The furthest a `DateTime` can be from the epoch.
  static const int _maxSeconds = 8640000000000;

  static Future<String> write(License license, KeyPair keys) async {
    final payload = json.encode({
      'pc': license.pc,
      'issuedAt':
          license.issuedAt.millisecondsSinceEpoch ~/
          Duration.millisecondsPerSecond,
      'until': formatDay(license.until),
    });
    final text = '$_prefix:${base64.encode(utf8.encode(payload))}';
    final signature = await Ed25519().sign(utf8.encode(text), keyPair: keys);
    return '$text:${base64.encode(signature.bytes)}';
  }

  /// Throws a [FormatException] when [text] does not have that form. It does
  /// not check who signed it: that is `LicenseVerifier`'s.
  static SignedLicense read(String text) {
    final parts = text.split(':');
    if (parts.length != 3 || parts.first != _prefix) {
      throw const FormatException('Not a license');
    }
    final [prefix, payload, signature] = parts;
    final signatureBytes = _decode(signature);
    if (signatureBytes.length != _signatureLength) {
      throw const FormatException('Not an Ed25519 signature');
    }
    return (
      license: _licenseOf(json.decode(utf8.decode(_decode(payload)))),
      signed: utf8.encode('$prefix:$payload'),
      signature: signatureBytes,
    );
  }

  static License _licenseOf(Object? payload) {
    if (payload
        case {
          'pc': final String pc,
          'issuedAt': final int issuedAt,
          'until': final String until,
        }
        when PcCode.isValid(pc) && issuedAt.abs() <= _maxSeconds) {
      return License(
        pc: pc,
        issuedAt: DateTime.fromMillisecondsSinceEpoch(
          issuedAt * Duration.millisecondsPerSecond,
          isUtc: true,
        ),
        until: parseDay(until),
      );
    }
    throw const FormatException('Not what a license says');
  }

  /// `dart:convert` also reads other ways to write Base64. Only the standard
  /// one is a license.
  static List<int> _decode(String text) {
    final bytes = base64.decode(text);
    if (base64.encode(bytes) != text) {
      throw const FormatException('Not standard Base64');
    }
    return bytes;
  }

  /// "2027-03-01".
  static String formatDay(DateTime day) => DateTime.utc(
    day.year,
    day.month,
    day.day,
  ).toIso8601String().split('T')[0];

  /// Throws a [FormatException] for any other form, and for a day that does not
  /// exist: `DateTime.parse` reads 30 February as 2 March.
  static DateTime parseDay(String text) {
    if (!_day.hasMatch(text)) throw FormatException('Not a day', text);
    final [year, month, day] = text.split('-').map(int.parse).toList();
    final parsed = DateTime(year, month, day);
    if (formatDay(parsed) != text) {
      throw FormatException('That day does not exist', text);
    }
    return parsed;
  }
}
