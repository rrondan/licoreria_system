import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/logging/app_logger.dart';
import 'package:licoreria_system/core/logging/log_level.dart';

/// `AppLogger` — ADR-0020, rules 1-4, 6, 8, against a real temp directory.
///
/// Not a mock: rotation is filesystem behaviour (rename, delete, byte-size
/// checks), and a double would only prove the double rotates.
void main() {
  late Directory directory;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('app_logger_test_');
  });

  tearDown(() {
    if (directory.existsSync()) directory.deleteSync(recursive: true);
  });

  File logFile() => File('${directory.path}/${AppLogger.fileName}');

  /// Waits for every write queued so far — not a fixed sleep. A 50 ms sleep
  /// was sometimes too short on Windows: a read saw a half-written file, or
  /// tearDown hit a file still held open (W4, 2026-12-08).
  Future<void> settle(AppLogger logger) => logger.pendingWrites;

  group('level filtering', () {
    test(
      'should not write a call below the configured minimum level',
      () async {
        // Arrange
        final logger = AppLogger(
          directory: directory,
          minLevel: LogLevel.warning,
        );

        // Act
        logger.v('verbose');
        logger.d('debug');
        logger.i('info');
        await settle(logger);

        // Assert
        // ADR-0020 rule 2: the destination exists, but nothing below the
        // configured floor reaches it.
        expect(logFile().existsSync(), isFalse);
      },
    );

    test(
      'should write a call at or above the configured minimum level',
      () async {
        // Arrange
        final logger = AppLogger(
          directory: directory,
          minLevel: LogLevel.warning,
        );

        // Act
        logger.w('advertencia');
        logger.e('error');
        await settle(logger);

        // Assert
        final lines = logFile().readAsLinesSync();
        expect(lines, hasLength(2));
        expect(lines[0], contains('advertencia'));
        expect(lines[1], contains('error'));
      },
    );

    test(
      'should default to info, matching AppConfig.logLevel\'s default',
      () async {
        // Arrange
        final logger = AppLogger(directory: directory);

        // Act
        logger.d('no debiera aparecer');
        logger.i('sí debiera aparecer');
        await settle(logger);

        // Assert
        final lines = logFile().readAsLinesSync();
        expect(lines, hasLength(1));
        expect(lines.single, contains('sí debiera aparecer'));
      },
    );
  });

  group('line format', () {
    test('should write a UTC ISO-8601 timestamp, the level letter and the '
        'message', () async {
      // Arrange
      final logger = AppLogger(directory: directory);

      // Act
      logger.i('catálogo cargado');
      await settle(logger);

      // Assert
      final line = logFile().readAsLinesSync().single;
      expect(
        line,
        matches(RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d+Z I .+$')),
      );
      expect(line, contains('catálogo cargado'));
    });

    test('should append the error and the stack trace when given', () async {
      // Arrange
      final logger = AppLogger(directory: directory);
      final stackTrace = StackTrace.current;

      // Act
      logger.e('fallo al guardar', error: 'boom', stackTrace: stackTrace);
      await settle(logger);

      // Assert
      final content = logFile().readAsStringSync();
      expect(content, contains('fallo al guardar'));
      expect(content, contains('— boom'));
      expect(content, contains(stackTrace.toString().split('\n').first));
    });

    test('should write the message alone when no error or stack trace is '
        'given', () async {
      // Arrange
      final logger = AppLogger(directory: directory);

      // Act
      logger.i('mensaje simple');
      await settle(logger);

      // Assert
      final line = logFile().readAsLinesSync().single;
      expect(line, isNot(contains('—')));
    });
  });

  group('rotation', () {
    test(
      'should rotate app.log to app.log.1 once the size limit is crossed',
      () async {
        // Arrange — a byte limit small enough that one line already exceeds it.
        final logger = AppLogger(
          directory: directory,
          maxFileBytes: 10,
          retainedFiles: 3,
        );

        // Act
        logger.i('primera línea, ya pasa de 10 bytes ella sola');
        await settle(logger);
        logger.i('segunda línea');
        await settle(logger);

        // Assert
        // The second write finds app.log already over the limit and rotates
        // before appending, so the first line survives as app.log.1 and the
        // second is what app.log holds now.
        final rotated = File('${directory.path}/${AppLogger.fileName}.1');
        expect(rotated.existsSync(), isTrue);
        expect(rotated.readAsStringSync(), contains('primera línea'));
        expect(logFile().readAsStringSync(), contains('segunda línea'));
        expect(logFile().readAsStringSync(), isNot(contains('primera línea')));
      },
    );

    test('should retain exactly N files total, dropping the oldest', () async {
      // Arrange
      final logger = AppLogger(
        directory: directory,
        maxFileBytes: 1, // every single write exceeds this
        retainedFiles: 3,
      );

      // Act — five writes, each one forcing a rotation of whatever came
      // before it.
      for (var i = 1; i <= 5; i++) {
        logger.i('línea $i');
        await settle(logger);
      }

      // Assert
      // 3 retained: app.log (línea 5), app.log.1 (línea 4), app.log.2
      // (línea 3). Línea 1 and línea 2 are gone.
      expect(logFile().readAsStringSync(), contains('línea 5'));
      expect(
        File('${directory.path}/${AppLogger.fileName}.1').readAsStringSync(),
        contains('línea 4'),
      );
      expect(
        File('${directory.path}/${AppLogger.fileName}.2').readAsStringSync(),
        contains('línea 3'),
      );
      expect(
        File('${directory.path}/${AppLogger.fileName}.3').existsSync(),
        isFalse,
      );
    });

    test(
      'should just clear the file when retainedFiles is below 2, rather '
      'than rotate into a file that would immediately need dropping',
      () async {
        // Arrange
        final logger = AppLogger(
          directory: directory,
          maxFileBytes: 1,
          retainedFiles: 1,
        );

        // Act
        logger.i('línea 1');
        await settle(logger);
        logger.i('línea 2');
        await settle(logger);

        // Assert
        expect(logFile().readAsStringSync(), contains('línea 2'));
        expect(logFile().readAsStringSync(), isNot(contains('línea 1')));
        expect(
          File('${directory.path}/${AppLogger.fileName}.1').existsSync(),
          isFalse,
        );
      },
    );
  });

  group('write failures', () {
    test('should not let a failed write propagate to the caller', () {
      // Arrange — a directory that does not exist: the write inside it fails.
      final missing = Directory('${directory.path}/no-existe');
      final logger = AppLogger(directory: missing, onWriteFailure: (_) {});

      // Act & Assert
      // v/d/i/w/e all return void and are fire-and-forget by design
      // (ADR-0020's accepted cost: a slow or broken disk must never stall a
      // sale). Calling them must not throw synchronously, and the async
      // failure inside must not surface as an unhandled rejection either —
      // if it did, this test would fail via the zone's uncaught-error
      // reporting, not via a thrown exception here.
      expect(() => logger.e('esto va a fallar al escribir'), returnsNormally);
    });

    test('should report a failed write through onWriteFailure — caught, but '
        'not silenced', () async {
      // Arrange
      final missing = Directory('${directory.path}/no-existe');
      final reports = <String>[];
      final logger = AppLogger(directory: missing, onWriteFailure: reports.add);

      // Act
      logger.e('fallo real de disco');
      await settle(logger);

      // Assert
      // The failure is neither thrown nor dropped: something legible about
      // it reaches the one channel left once the log itself is what broke.
      expect(reports, hasLength(1));
      expect(reports.single, contains('AppLogger failed to write'));
      expect(reports.single, contains(AppLogger.fileName));
    });

    test(
      'should keep working on the next call after a write failure clears',
      () async {
        // Arrange — fails once (directory missing), then the directory is
        // created before the next call.
        final target = Directory('${directory.path}/aparece-despues');
        final logger = AppLogger(directory: target, onWriteFailure: (_) {});

        // Act
        logger.i('mientras no existe el directorio');
        await settle(logger);
        target.createSync();
        logger.i('ya existe el directorio');
        await settle(logger);

        // Assert
        // The write queue's catchError recovers per-write rather than
        // poisoning every write after the first failure.
        final file = File('${target.path}/${AppLogger.fileName}');
        expect(file.existsSync(), isTrue);
        expect(file.readAsStringSync(), contains('ya existe el directorio'));
        expect(file.readAsStringSync(), isNot(contains('mientras no existe')));
      },
    );
  });
}
