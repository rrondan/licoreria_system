import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/license/license.dart';
import 'package:licoreria_system/core/license/license_build.dart';
import 'package:licoreria_system/core/license/license_days.dart';
import 'package:licoreria_system/core/license/license_status.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/license/constants/license_strings.dart';
import 'package:licoreria_system/features/license/data/datasources/license_file_data_source.dart';
import 'package:licoreria_system/features/license/data/repositories/license_repository_impl.dart';
import 'package:licoreria_system/features/license/domain/entities/loaded_license.dart';
import 'package:licoreria_system/features/license/domain/entities/stored_license.dart';
import 'package:licoreria_system/features/license/domain/usecases/license_watch.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/backup_mocks.dart';
import '../../../../support/fake_clock.dart';
import '../../../../support/license_fixtures.dart';
import '../../../../support/license_mocks.dart';

void main() {
  late TestKeys keys;
  late FakeLicenseFile file;
  late FakePcCodeReader pcCode;
  late FakeLicenseDatabase database;
  late FakeClock clock;
  late MockAppLogger logger;
  late LicenseRepositoryImpl repository;

  /// The app, started again: what was only in memory is gone.
  LicenseRepositoryImpl startApp({bool isDemo = false}) =>
      LicenseRepositoryImpl(
        file,
        pcCode,
        database,
        LicenseBuild(
          isRelease: false,
          isDemo: isDemo,
          testPcCode: '',
          testPublicKey: keys.publicKey,
        ),
        clock,
        logger,
      );

  const failure = AppError.persistence(
    message: 'no se pudo',
    code: null,
    context: null,
  );
  final until = DateTime(2027, 3);
  final active = LicenseStatus.active(until: until);
  DateTime december(int day) => DateTime(2026, 12, day);

  setUpAll(() async => keys = await TestKeys.generate());

  setUp(() {
    file = FakeLicenseFile();
    pcCode = FakePcCodeReader();
    database = FakeLicenseDatabase();
    clock = FakeClock();
    logger = MockAppLogger();
    repository = startApp();
  });

  /// Puts [license] in the file, used up to yesterday.
  Future<StoredLicense> store(License license, {LicenseDays? days}) async =>
      file.stored = StoredLicense(
        text: await keys.issue(license),
        days:
            days ?? LicenseDays(leftBehind: december(8), noted: [december(9)]),
      );

  Future<Result<LoadedLicense, AppError>> load(License license) async =>
      repository.keep(await keys.issue(license), license);

  int logged() =>
      verify(() => logger.e(any(), error: any(named: 'error'))).callCount;

  group('the status', () {
    test('BR-128: with no file, or one that is no license of this PC, there '
        'should be none', () async {
      expect(await repository.check(), const LicenseStatus.none());

      for (final text in [
        'hola',
        await keys.issue(buildLicense(pc: anotherPcCode)),
        await (await TestKeys.generate()).issue(buildLicense()),
      ]) {
        file.stored = StoredLicense(text: text, days: null);
        expect(await repository.check(), const LicenseStatus.none());
      }
      expect(file.writes, 0);
    });

    // What `installer/test.ps1` relies on: it leaves one that is no license,
    // and looks for the same text after an update.
    test('BR-128: a file that is no license should stay as it was', () async {
      final folder = Directory.systemTemp.createTempSync('license');
      addTearDown(() => folder.deleteSync(recursive: true));
      final onDisk = File('${folder.path}/license.txt')
        ..writeAsStringSync('installer test\r\n');
      final app = LicenseRepositoryImpl(
        LicenseFileDataSource(() async => folder),
        pcCode,
        database,
        LicenseBuild(
          isRelease: false,
          isDemo: false,
          testPcCode: '',
          testPublicKey: keys.publicKey,
        ),
        clock,
        logger,
      );

      expect(await app.check(), const LicenseStatus.none());

      expect(onDisk.readAsStringSync(), 'installer test\r\n');
    });

    test('BR-128: a good license should be active, and today noted '
        'once', () async {
      final stored = await store(buildLicense());

      expect(await repository.check(), active);
      expect(await repository.check(), active);

      expect(
        file.stored,
        stored.copyWith(
          days: LicenseDays(
            leftBehind: december(8),
            noted: [december(9), december(10)],
          ),
        ),
      );
      expect(file.writes, 1);
    });

    test('BR-128, BR-10: after midnight it should still be the day '
        'before', () async {
      await store(buildLicense(until: december(10)));
      clock.current = DateTime(2026, 12, 11, 0, 30);

      expect(
        await repository.check(),
        LicenseStatus.expiring(until: december(10), isLastDay: true),
      );
      expect(file.stored!.days!.noted.last, december(10));
    });

    test('BR-128: damaged days should start again', () async {
      file.stored = StoredLicense(
        text: await keys.issue(buildLicense()),
        days: null,
      );

      expect(await repository.check(), active);

      // Issued on the 1st, and used today.
      expect(
        file.stored!.days,
        LicenseDays(leftBehind: DateTime(2026, 11, 30), noted: [december(10)]),
      );
    });

    test('BR-128: a clock behind should note nothing', () async {
      final stored = await store(
        buildLicense(),
        days: LicenseDays(leftBehind: december(20), noted: const []),
      );

      expect(
        await repository.check(),
        LicenseStatus.clockBehind(now: december(10)),
      );
      expect(file.stored, stored);
      expect(file.writes, 0);
    });
  });

  group('failures', () {
    final causes = <String, void Function(AppError?)>{
      'the file': (failure) => file.readFailure = failure,
      "the PC's code": (failure) => pcCode.failure = failure,
      'the cutoff': (failure) => database.failure = failure,
    };
    for (final MapEntry(key: name, value: setFailure) in causes.entries) {
      test('BR-128: $name that cannot be read should leave the status known '
          'before, and be logged once', () async {
        await store(buildLicense());
        await repository.check();
        setFailure(failure);

        expect(await repository.check(), active);
        expect(await repository.check(), active);
        expect(logged(), 1);

        // Once it is over, another one is news.
        setFailure(null);
        await repository.check();
        setFailure(failure);
        await repository.check();
        expect(logged(), 1);
      });

      test('BR-128: $name that cannot be read, with nothing known, should not '
          'sell', () async {
        await store(buildLicense());
        setFailure(failure);

        expect(await repository.check(), const LicenseStatus.unreadable());
        expect(logged(), 1);
      });
    }

    test('BR-128: a full disk should not stop a sale, and the days should '
        'stay in memory', () async {
      // Arrange — two days go by with nothing written.
      await store(buildLicense());
      file.writeFailure = failure;
      expect(await repository.check(), active);
      clock.current = DateTime(2026, 12, 11, 10);
      expect(await repository.check(), active);
      expect(logged(), 1);

      // Act — the 9th was left behind only in memory.
      clock.current = DateTime(2026, 12, 8, 10);

      // Assert
      expect(await repository.check(), isA<LicenseClockBehind>());
      file.writeFailure = null;
      clock.current = DateTime(2026, 12, 11, 10);
      await repository.check();
      expect(
        file.stored!.days,
        LicenseDays(
          leftBehind: december(9),
          noted: [december(10), december(11)],
        ),
      );
    });
  });

  group('watching', () {
    test('BR-128: listening should work it out, and only a change should be '
        'said', () async {
      // Arrange
      await store(buildLicense());
      final seen = <LicenseStatus>[];
      final status = repository.watchStatus().listen(seen.add);
      addTearDown(status.cancel);
      await pumpEventQueue();
      expect(seen, [active]);

      // Act
      await repository.check();
      await pumpEventQueue();
      expect(seen, [active]);
      clock.current = DateTime(2026, 12, 2, 10);
      await repository.check();
      await pumpEventQueue();

      // Assert
      expect(seen.last, LicenseStatus.clockBehind(now: december(2)));
    });

    test('BR-128: a license loaded should reach whoever is watching', () async {
      final seen = <LicenseStatus>[];
      final status = repository.watchStatus().listen(seen.add);
      addTearDown(status.cancel);
      await pumpEventQueue();

      await load(buildLicense());
      await pumpEventQueue();

      expect(seen, [const LicenseStatus.none(), active]);
    });
  });

  group('loading', () {
    test('BR-128: should keep it and say until when', () async {
      final result = await load(buildLicense());

      expect(result.dataOrNull, LoadedLicense(until: until, hasEnded: false));
      expect(file.stored!.text, await keys.issue(buildLicense()));
      expect(await repository.check(), active);
    });

    test('BR-128: an expired one should be accepted, and say so', () async {
      final result = await load(
        buildLicense(issuedAt: december(9), until: december(1)),
      );

      expect(
        result.dataOrNull,
        LoadedLicense(until: december(1), hasEnded: true),
      );
      expect(await repository.check(), isA<LicenseExpired>());
    });

    test('BR-128: one issued before the one kept should be refused, and '
        'change nothing', () async {
      final stored = await store(buildLicense(issuedAt: december(5)));

      final result = await load(buildLicense(issuedAt: december(4)));

      expect(
        result.errorOrNull,
        isA<BusinessError>()
            .having((e) => e.message, 'message', LicenseStrings.olderThanKept)
            .having((e) => e.code, 'code', 'BR-128'),
      );
      expect(file.stored, stored);
    });

    test('BR-128: the same one again should keep its days', () async {
      final license = buildLicense();
      await store(
        license,
        days: LicenseDays(leftBehind: december(20), noted: const []),
      );

      expect((await load(license)).errorOrNull, isNull);

      expect(file.stored!.days!.leftBehind, december(20));
      expect(await repository.check(), isA<LicenseClockBehind>());
    });

    test('BR-128: one issued later should start the days again', () async {
      await store(
        buildLicense(),
        days: LicenseDays(leftBehind: december(20), noted: const []),
      );

      await load(buildLicense(issuedAt: DateTime(2026, 12, 10, 9)));

      expect(
        file.stored!.days,
        LicenseDays(leftBehind: december(9), noted: [december(10)]),
      );
      expect(await repository.check(), active);
    });

    test('BR-128: with none valid kept, or one that cannot be read, any good '
        'one should do', () async {
      final late = await keys.issue(
        buildLicense(pc: anotherPcCode, issuedAt: december(9)),
      );
      file.stored = StoredLicense(text: late, days: null);
      expect((await load(buildLicense())).errorOrNull, isNull);

      await store(buildLicense(issuedAt: december(9)));
      file.readFailure = failure;
      expect((await load(buildLicense())).errorOrNull, isNull);
      expect(logged(), 1);
      expect(file.stored!.text, await keys.issue(buildLicense()));
    });

    test('BR-128: one that cannot be saved should be refused, and leave the '
        'status as it was', () async {
      final stored = await store(buildLicense(until: december(20)));
      final before = await repository.check();
      final kept = file.stored;
      file.writeFailure = failure;

      final result = await load(buildLicense(issuedAt: december(9)));

      expect(result.errorOrNull, failure);
      expect(file.stored, kept);
      expect(file.stored!.text, stored.text);
      expect(await repository.check(), before);
    });

    test('BR-128: after a load, the status should be of the new one even if '
        'nothing can be read any more', () async {
      await store(buildLicense(until: december(1)));
      expect(await repository.check(), isA<LicenseExpired>());
      file.readFailure = failure;

      await load(buildLicense(issuedAt: december(9)));

      expect(await repository.check(), active);
    });

    test('BR-128: a load during a check should stay in the file', () async {
      // Arrange — the check has read the old one, and waits.
      await store(buildLicense());
      final gate = file.readGate = Completer<void>();
      final check = repository.check();
      await pumpEventQueue();
      expect(file.reads, 1);

      // Act
      final renewed = buildLicense(
        issuedAt: december(9),
        until: DateTime(2028, 3),
      );
      final loading = load(renewed);
      await pumpEventQueue();
      file.readGate = null;
      gate.complete();
      await check;
      await loading;

      // Assert
      expect(file.stored!.text, await keys.issue(renewed));
    });
  });

  group('BR-128: a demo that is not a release', () {
    setUp(() => repository = startApp(isDemo: true));

    test('should need none, and neither read nor write', () async {
      file.readFailure = failure;

      expect(await repository.check(), const LicenseStatus.notRequired());

      expect(file.reads, 0);
      expect(file.writes, 0);
    });

    test('should load one all the same', () async {
      expect((await load(buildLicense())).dataOrNull?.until, until);

      expect(file.stored!.text, await keys.issue(buildLicense()));
      expect(await repository.check(), const LicenseStatus.notRequired());
    });
  });

  testWidgets('BR-128: a clock corrected should be seen by itself within a '
      'minute', (tester) async {
    // Arrange
    await store(
      buildLicense(),
      days: LicenseDays(leftBehind: december(9), noted: const []),
    );
    clock.current = DateTime(2026, 12, 1, 10);
    // Made here, so that it runs in the time of this test.
    repository = startApp();
    final watch = LicenseWatch(repository);
    addTearDown(watch.stop);
    await watch.start();
    final seen = <LicenseStatus>[];
    final status = repository.watchStatus().listen(seen.add);
    addTearDown(status.cancel);
    await tester.pump();
    expect(seen, [LicenseStatus.clockBehind(now: december(1))]);

    // Act
    clock.current = tenAm;
    await tester.pump(const Duration(minutes: 1));

    // Assert
    expect(seen.last, active);
    await watch.stop();
  });
}
