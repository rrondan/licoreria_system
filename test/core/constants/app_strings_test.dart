import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';

void main() {
  group('AppStrings.replace', () {
    test('should substitute every placeholder when the map covers them', () {
      // Arrange
      const template = 'Quedan {count} unidades de {product}.';

      // Act
      final result = AppStrings.replace(template, {
        'count': '3',
        'product': 'Pilsen 650ml',
      });

      // Assert
      expect(result, 'Quedan 3 unidades de Pilsen 650ml.');
    });

    test('should substitute every occurrence when a placeholder repeats', () {
      // Arrange
      const template = '{name} no tiene stock. Revisa {name} en inventario.';

      // Act
      final result = AppStrings.replace(template, {'name': 'Cusqueña'});

      // Assert
      expect(result, 'Cusqueña no tiene stock. Revisa Cusqueña en inventario.');
    });

    test('should leave the placeholder visible when the map does not cover it', () {
      // Arrange
      const template = 'Faltan {count} unidades.';

      // Act
      final result = AppStrings.replace(template, const {});

      // Assert
      // Leaving `{count}` on screen is ugly and obvious, which is the point: a
      // silent empty substitution would ship a sentence missing a word and
      // nobody would notice.
      expect(result, 'Faltan {count} unidades.');
    });
  });

  group('persistence messages', () {
    test('should tell the operator what to do rather than what failed', () {
      // Arrange
      const messages = [
        AppStrings.persistenceDuplicate,
        AppStrings.persistenceMissingReference,
        AppStrings.persistenceRuleViolated,
        AppStrings.persistenceDiskFull,
        AppStrings.persistenceBusy,
        AppStrings.persistenceCorrupted,
        AppStrings.persistenceUnexpected,
        AppStrings.unknownFailure,
      ];

      // Act & Assert
      for (final message in messages) {
        // No technical vocabulary reaches the counter. The vision document makes
        // this a design constraint, not a nicety.
        expect(
          message.toLowerCase(),
          isNot(
            anyOf(contains('sqlite'), contains('exception'), contains('null')),
          ),
          reason: 'message leaks implementation detail: $message',
        );
        expect(message.trim(), isNotEmpty);
      }
    });
  });

  test('endSentence adds one period, never two', () {
    expect(AppStrings.endSentence('Caja del 9 dic.'), 'Caja del 9 dic.');
    expect(AppStrings.endSentence('Caja de ayer'), 'Caja de ayer.');
  });
}
