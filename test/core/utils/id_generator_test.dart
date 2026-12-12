import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/utils/id_generator.dart';

/// ADR-0026 — UUID **v7**, generated on the client, from the first migration.
///
/// This file is four assertions against a decision that cannot be walked back:
/// changing the primary key with real sales in the database means rewriting every
/// row and every foreign key. The version nibble is what makes it v7 rather than v4,
/// and nothing else in the suite would notice if `IdGenerator.newId` quietly started
/// returning v4 — every other test would keep passing, because a v4 id is still a
/// valid `TEXT` primary key. It would only show up years later, as index
/// fragmentation nobody can attribute.
void main() {
  group('IdGenerator.newId', () {
    test('ADR-0026: should generate a UUID v7, not v4', () {
      // Arrange & Act
      final id = IdGenerator.newId();

      // Assert
      // Byte 6 high nibble is the version. Position 14 of the canonical string,
      // because the two hyphens before it fall at 8 and 13.
      //
      // v7 over v4 for index locality: random keys fragment a B-tree, and with tens
      // of thousands of sales a year the difference is measurable.
      expect(id[14], '7', reason: 'version nibble of $id');
    });

    test('should produce the canonical 36-character form', () {
      // Arrange & Act
      final id = IdGenerator.newId();

      // Assert
      // The shape the schema stores: 36 characters of TEXT, not 16 bytes of BLOB.
      // ADR-0026 accepts the extra space openly.
      expect(id, hasLength(36));
      expect(
        id,
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-'
            r'[0-9a-f]{12}$',
          ),
        ),
        reason: 'not a canonical v7 with an RFC 4122 variant: $id',
      );
    });

    test('should be unique across a batch', () {
      // Arrange & Act
      final ids = List.generate(1000, (_) => IdGenerator.newId());

      // Assert
      // A thousand generated inside the same millisecond is the case v7 has to get
      // right: it is time-ordered, so the timestamp prefix repeats and only the
      // random tail separates them. A collision here would be a duplicate primary
      // key at the counter.
      expect(ids.toSet(), hasLength(1000));
    });

    test(
      'should sort in generation order, which is why v7 was chosen',
      () async {
        // Arrange
        final first = IdGenerator.newId();
        // v7's timestamp has millisecond resolution, so the gap has to exceed one.
        await Future<void>.delayed(const Duration(milliseconds: 5));
        final second = IdGenerator.newId();

        // Act
        final sorted = [second, first]..sort();

        // Assert
        // Time-sortability is the entire reason for v7 over v4, and it is the property
        // that keeps insert locality in the index.
        expect(sorted, [first, second]);
      },
    );
  });
}
