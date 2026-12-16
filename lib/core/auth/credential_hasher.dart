import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:injectable/injectable.dart';
import 'package:meta/meta.dart';

/// A salted hash, as stored in `users`: `pin_hash` / `pin_salt`, or the recovery
/// pair.
typedef HashedSecret = ({String hash, String salt});

/// Hashes and verifies PINs and recovery codes — BR-111, BR-116.
///
/// **PBKDF2-HMAC-SHA256 with a random 16-byte salt per secret.** The hash is
/// stored self-describing, `pbkdf2-sha256$<iterations>$<base64>`, so the cost can
/// be raised later without a migration: an old hash keeps verifying with the
/// iterations it was made with.
///
/// What this protects, honestly (ADR-0036, accepted costs): a 4-digit PIN has
/// 10,000 values, so anyone holding the SQLite file can try them all. The salt and
/// the iterations make that take minutes rather than milliseconds, and they keep
/// the PIN out of plain sight — which is the threat the ADR names: the assistant
/// reading the shopkeeper's PIN, not an attacker with the database. The recovery
/// code is 12 characters from a 32-symbol alphabet, about 60 bits, and is not
/// brute-forceable that way.
///
/// The work runs in a separate isolate, so a sign-in never freezes the counter.
///
/// In `core/` because two features verify a PIN: sign-in, and the purchase's
/// authorization (BR-115). Hashing and verifying share the scheme, so the class
/// moved whole.
@lazySingleton
class CredentialHasher {
  @factoryMethod
  CredentialHasher() : this._(defaultIterations, Random.secure());

  /// A cheap hasher for tests. The algorithm is identical; only the cost differs.
  @visibleForTesting
  CredentialHasher.forTesting({int iterations = 1, Random? random})
    : this._(iterations, random ?? Random(42));

  CredentialHasher._(this.iterations, this._random);

  /// Tuned to about a third of a second on the development PC, which an
  /// entry-level store PC will roughly double. Raise it, never lower it: hashes
  /// already stored keep their own count.
  static const int defaultIterations = 120000;

  static const String _scheme = 'pbkdf2-sha256';
  static const int _saltLength = 16;

  /// No `0`/`O`, no `1`/`I`: the code is read off paper.
  static const String _recoveryAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static const int _recoveryLength = 12;

  final int iterations;
  final Random _random;

  Future<HashedSecret> hash(String secret) async {
    final salt = Uint8List.fromList(
      List.generate(_saltLength, (_) => _random.nextInt(256)),
    );
    final cost = iterations;
    final derived = await Isolate.run(
      () => pbkdf2(utf8.encode(secret), salt, cost),
    );
    return (
      hash: '$_scheme\$$cost\$${base64.encode(derived)}',
      salt: base64.encode(salt),
    );
  }

  /// Whether [secret] produces [stored]. A malformed stored hash verifies
  /// nothing rather than throwing: it can only come from a broken row, and the
  /// answer for a broken row is "no".
  Future<bool> verify(String secret, HashedSecret stored) async {
    final parts = stored.hash.split(r'$');
    if (parts.length != 3 || parts[0] != _scheme) return false;
    final cost = int.tryParse(parts[1]);
    if (cost == null || cost < 1) return false;

    final List<int> expected;
    final List<int> salt;
    try {
      expected = base64.decode(parts[2]);
      salt = base64.decode(stored.salt);
    } on FormatException {
      return false;
    }

    final derived = await Isolate.run(
      () => pbkdf2(utf8.encode(secret), salt, cost),
    );
    return _constantTimeEquals(derived, expected);
  }

  /// A fresh recovery code, normalized: 12 characters, no dashes.
  String newRecoveryCode() => String.fromCharCodes(
    List.generate(
      _recoveryLength,
      (_) => _recoveryAlphabet.codeUnitAt(
        _random.nextInt(_recoveryAlphabet.length),
      ),
    ),
  );

  /// `ABCD2345EFGH` → `ABCD-2345-EFGH`, for reading and writing down.
  static String formatRecoveryCode(String normalized) {
    final groups = <String>[];
    for (var i = 0; i < normalized.length; i += 4) {
      groups.add(normalized.substring(i, min(i + 4, normalized.length)));
    }
    return groups.join('-');
  }

  /// PBKDF2 (RFC 8018) with HMAC-SHA256, one 32-byte block — exactly the digest
  /// length, so the second block is never needed. Static and top-level-safe so it
  /// can cross into an isolate.
  @visibleForTesting
  static List<int> pbkdf2(List<int> password, List<int> salt, int iterations) {
    final hmac = Hmac(sha256, password);
    var block = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final result = List<int>.of(block);
    for (var i = 1; i < iterations; i++) {
      block = hmac.convert(block).bytes;
      for (var j = 0; j < result.length; j++) {
        result[j] ^= block[j];
      }
    }
    return result;
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var difference = 0;
    for (var i = 0; i < a.length; i++) {
      difference |= a[i] ^ b[i];
    }
    return difference == 0;
  }
}
