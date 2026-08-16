import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/logging/log_level.dart';

void main() {
  group('LogLevel.fromName', () {
    test('should parse every declared level name', () {
      // Arrange & Act & Assert
      for (final level in LogLevel.values) {
        expect(LogLevel.fromName(level.name), level);
      }
    });

    test('should fall back to info on an unrecognised name, not throw', () {
      // Arrange & Act & Assert
      // A typo in --dart-define=LOG_LEVEL must not crash the app before it
      // can log that it happened.
      expect(LogLevel.fromName('trace'), LogLevel.info);
      expect(LogLevel.fromName(''), LogLevel.info);
      expect(LogLevel.fromName('INFO'), LogLevel.info); // case-sensitive
    });
  });

  group('LogLevel.letter', () {
    test('should be the single uppercase first letter of the level name', () {
      // Arrange & Act & Assert
      expect(LogLevel.verbose.letter, 'V');
      expect(LogLevel.debug.letter, 'D');
      expect(LogLevel.info.letter, 'I');
      expect(LogLevel.warning.letter, 'W');
      expect(LogLevel.error.letter, 'E');
    });
  });

  group('LogLevel ordering', () {
    test('should order from verbose (least severe) to error (most severe)',
        () {
      // Arrange & Act & Assert
      // AppLogger._log compares .index directly to decide what to filter;
      // this is the ordering that comparison depends on.
      expect(LogLevel.values, [
        LogLevel.verbose,
        LogLevel.debug,
        LogLevel.info,
        LogLevel.warning,
        LogLevel.error,
      ]);
    });
  });
}
