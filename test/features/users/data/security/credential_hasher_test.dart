import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/users/data/security/credential_hasher.dart';

String _hex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

void main() {
  group('pbkdf2', () {
    // Published PBKDF2-HMAC-SHA256 vectors (the RFC 6070 inputs, SHA-256
    // outputs, dkLen 32). A hand-rolled KDF is only trustworthy against them.
    final password = utf8.encode('password');
    final salt = utf8.encode('salt');

    test('should match the vector for 1 iteration', () {
      expect(
        _hex(CredentialHasher.pbkdf2(password, salt, 1)),
        '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
      );
    });

    test('should match the vector for 2 iterations', () {
      expect(
        _hex(CredentialHasher.pbkdf2(password, salt, 2)),
        'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43',
      );
    });

    test('should match the vector for 4096 iterations', () {
      expect(
        _hex(CredentialHasher.pbkdf2(password, salt, 4096)),
        'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a',
      );
    });
  });

  group('hash and verify', () {
    final hasher = CredentialHasher.forTesting(iterations: 3);

    test(
      'BR-111: should store a salted, self-describing hash, never the PIN',
      () async {
        // Act
        final stored = await hasher.hash('1234');

        // Assert
        expect(stored.hash, startsWith(r'pbkdf2-sha256$3$'));
        expect(stored.hash, isNot(contains('1234')));
        expect(base64.decode(stored.salt), hasLength(16));
      },
    );

    test('should verify the right PIN and reject a wrong one', () async {
      // Arrange
      final stored = await hasher.hash('1234');

      // Act & Assert
      expect(await hasher.verify('1234', stored), isTrue);
      expect(await hasher.verify('1235', stored), isFalse);
    });

    test('should give the same PIN a different hash for each user', () async {
      // Act
      final first = await hasher.hash('1234');
      final second = await hasher.hash('1234');

      // Assert
      // Two people may share a PIN; their rows must not show it.
      expect(first.hash, isNot(second.hash));
      expect(first.salt, isNot(second.salt));
    });

    test(
      'should verify with the iterations stored in the hash, not its own',
      () async {
        // Arrange
        final stored = await CredentialHasher.forTesting(iterations: 5)
            .hash('9999');

        // Act & Assert
        // A hash made before the cost was raised keeps working after it is.
        expect(await hasher.verify('9999', stored), isTrue);
      },
    );

    test('should verify nothing against a malformed row', () async {
      expect(
        await hasher.verify('1234', (hash: 'garbage', salt: 'x')),
        isFalse,
      );
      expect(
        await hasher.verify('1234', (hash: r'pbkdf2-sha256$0$AAAA', salt: '')),
        isFalse,
      );
    });
  });

  group('recovery code', () {
    test('BR-116: should be 12 characters from the unambiguous alphabet', () {
      // Act
      final code = CredentialHasher.forTesting().newRecoveryCode();

      // Assert
      expect(code, matches(RegExp(r'^[A-HJ-NP-Z2-9]{12}$')));
    });

    test('should be formatted in groups of four for writing down', () {
      expect(
        CredentialHasher.formatRecoveryCode('ABCD2345EFGH'),
        'ABCD-2345-EFGH',
      );
    });
  });
}
