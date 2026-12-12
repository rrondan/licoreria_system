import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';

void main() {
  group('AppError', () {
    test('should expose message on the sealed type when the variant is any of '
        'the six', () {
      // Arrange
      const errors = <AppError>[
        AppError.persistence(message: 'p', code: null, context: null),
        AppError.hardware(message: 'h', code: null, context: null),
        AppError.validation(message: 'v', code: null, context: null),
        AppError.business(message: 'b', code: null, context: null),
        AppError.sync(message: 's', code: null, context: null),
        AppError.unknown(message: 'u', code: null, context: null),
      ];

      // Act
      final messages = errors.map((error) => error.message).toList();

      // Assert
      // The UI reads `error.message` and never switches on the variant
      // (ADR-0002, rule 6), so the getter has to exist on the supertype.
      expect(messages, ['p', 'h', 'v', 'b', 's', 'u']);
    });

    test('should be exhaustively matchable when switched over', () {
      // Arrange
      const error = AppError.business(
        message: 'sin sesión abierta',
        code: 'BR-20',
        context: null,
      );

      // Act
      // The compiler rejects this switch if a variant is added and not covered.
      // That is the entire reason the taxonomy is sealed.
      final label = switch (error) {
        PersistenceError() => 'persistence',
        HardwareError() => 'hardware',
        ValidationError() => 'validation',
        BusinessError() => 'business',
        SyncError() => 'sync',
        UnknownError() => 'unknown',
      };

      // Assert
      expect(label, 'business');
    });

    test('should compare structurally when two errors carry the same data', () {
      // Arrange
      const first = AppError.persistence(
        message: 'x',
        code: '2067',
        context: 'products',
      );
      const second = AppError.persistence(
        message: 'x',
        code: '2067',
        context: 'products',
      );

      // Act & Assert
      expect(first, second);
      expect(first.hashCode, second.hashCode);
    });
  });

  group('AppErrorFactories', () {
    test('should build a persistence variant carrying the shared message when '
        'a constraint is violated', () {
      // Arrange & Act
      final duplicate = AppErrorFactories.persistenceDuplicate(code: '2067');
      final missingReference = AppErrorFactories.persistenceMissingReference(
        code: '787',
      );
      final ruleViolated = AppErrorFactories.persistenceRuleViolated(
        code: '275',
      );

      // Assert
      expect(duplicate, isA<PersistenceError>());
      expect(duplicate.message, AppStrings.persistenceDuplicate);
      expect(duplicate.code, '2067');

      expect(missingReference, isA<PersistenceError>());
      expect(missingReference.message, AppStrings.persistenceMissingReference);

      expect(ruleViolated, isA<PersistenceError>());
      expect(ruleViolated.message, AppStrings.persistenceRuleViolated);
    });

    test('should build the operator-actionable variants when the disk is full '
        'or the database is busy', () {
      // Arrange & Act
      final diskFull = AppErrorFactories.persistenceDiskFull();
      final busy = AppErrorFactories.persistenceBusy();

      // Assert
      // These two are separated from the rest because they are the persistence
      // failures the shopkeeper can act on herself.
      expect(diskFull.message, AppStrings.persistenceDiskFull);
      expect(busy.message, AppStrings.persistenceBusy);
    });

    test('should build a corruption variant telling the operator to stop when '
        'the database file is damaged', () {
      // Arrange & Act
      final corrupted = AppErrorFactories.persistenceCorrupted(context: 'open');

      // Assert
      expect(corrupted, isA<PersistenceError>());
      expect(corrupted.message, AppStrings.persistenceCorrupted);
      expect(corrupted.context, 'open');
    });

    test('should fall back explicitly when the failure is neither classified '
        'nor a database failure', () {
      // Arrange & Act
      final unexpectedDatabase = AppErrorFactories.persistenceUnexpected();
      final unexpected = AppErrorFactories.unexpected(context: 'seed');

      // Assert
      // An explicit fallback, never a silent one: the reference project routed
      // everything unclassified to `unknown` and lost the distinction.
      expect(unexpectedDatabase, isA<PersistenceError>());
      expect(unexpected, isA<UnknownError>());
      expect(unexpected.message, AppStrings.unknownFailure);
    });
  });
}
