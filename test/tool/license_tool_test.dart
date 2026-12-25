import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/license/license.dart';
import 'package:licoreria_system/core/license/license_verifier.dart';

import '../../tool/src/license_tool.dart';
import '../support/license_fixtures.dart';

void main() {
  late Directory home;
  late Directory folder;
  late DateTime now;
  late List<String> printed;

  /// Runs the tool and answers its exit code; what it says goes to [printed].
  Future<int> run(List<String> arguments) =>
      LicenseTool(home: home, now: () => now, say: printed.add).run(arguments);

  File key() => File('${folder.path}/private.key');
  File issued() => File('${folder.path}/issued.csv');

  setUp(() {
    home = Directory.systemTemp.createTempSync('license_tool_test');
    addTearDown(() => home.deleteSync(recursive: true));
    folder = Directory('${home.path}/licoreria-licencias');
    now = DateTime(2026, 12, 25, 10);
    printed = [];
  });

  /// The last thing printed, as the app reads it with this folder's key.
  Future<License> lastLicense({String pc = testPcCode}) async {
    final seed = base64.decode(key().readAsStringSync().trim());
    final pair = await Ed25519().newKeyPairFromSeed(seed);
    final public = await pair.extractPublicKey();
    final reading = await LicenseVerifier(
      publicKeys: [base64.encode(public.bytes)],
      pcCode: pc,
    ).verify(printed.last);
    return (reading as LicenseValid).license;
  }

  group('keys', () {
    test(
      'BR-128: should keep the private key and print the public one',
      () async {
        expect(await run(['keys']), 0);

        final seed = base64.decode(key().readAsStringSync().trim());
        final pair = await Ed25519().newKeyPairFromSeed(seed);
        final public = await pair.extractPublicKey();
        expect(seed, hasLength(32));
        expect(printed.join('\n'), contains(base64.encode(public.bytes)));
        expect(printed.join('\n'), contains('private.key'));
      },
    );

    test('should use the folder it is told', () async {
      folder = Directory('${home.path}/another');

      expect(await run(['keys', '--dir', folder.path]), 0);

      expect(key().existsSync(), isTrue);
    });

    test('should never replace a key', () async {
      await run(['keys']);
      final before = key().readAsStringSync();

      expect(await run(['keys']), 1);

      expect(key().readAsStringSync(), before);
    });

    test('should refuse a folder inside a git repository, or inside a '
        'worktree', () async {
      final repository = Directory('${home.path}/repository/.git')
        ..createSync(recursive: true);
      final worktree = Directory('${home.path}/worktree')..createSync();
      File('${worktree.path}/.git').writeAsStringSync('gitdir: elsewhere');

      for (final root in [repository.parent, worktree]) {
        folder = Directory('${root.path}/some/keys');

        expect(await run(['keys', '--dir', folder.path]), 1);
        expect(
          await run([
            'keys',
            '--dir',
            '${home.path}/x/../${root.uri.pathSegments[root.uri.pathSegments.length - 2]}/keys',
          ]),
          1,
        );

        expect(folder.existsSync(), isFalse);
        expect(printed.last, contains('git'));
      }
    });
  });

  group('issue', () {
    setUp(() async {
      await run(['keys']);
      printed.clear();
    });

    Future<int> issue(List<String> term, {String pc = testPcCode}) =>
        run(['issue', '--pc', pc, ...term]);

    test('BR-128: the app should accept what the tool issues', () async {
      expect(await issue(['--trial']), 0);

      final license = await lastLicense();
      expect(license.pc, testPcCode);
      expect(license.issuedAt, now.toUtc());
    });

    test('BR-128: a trial should last 3 calendar months', () async {
      now = DateTime(2026, 11, 30, 23);

      await issue(['--trial']);

      expect((await lastLicense()).until, DateTime(2027, 2, 28));
    });

    test('BR-128: --until should set the last day, a past one too', () async {
      await issue(['--until', '2026-12-17']);

      expect((await lastLicense()).until, DateTime(2026, 12, 17));
    });

    group('BR-128: a year', () {
      setUp(() => issue(['--until', '2027-03-25']));

      test('should be added to the old date', () async {
        now = DateTime(2027, 3, 1, 10);
        await issue(['--year']);
        expect((await lastLicense()).until, DateTime(2028, 3, 25));
      });

      test(
        'should be added to the old date on the last day of grace',
        () async {
          now = DateTime(2027, 4, 1, 23, 59);
          await issue(['--year']);
          expect((await lastLicense()).until, DateTime(2028, 3, 25));
        },
      );

      test('should count from today once the grace is over', () async {
        now = DateTime(2027, 4, 2);
        await issue(['--year']);
        expect((await lastLicense()).until, DateTime(2028, 4, 2));
      });

      test('should follow the last one issued to that PC', () async {
        await issue(['--until', '2027-06-10']);
        await issue(['--until', '2027-01-01'], pc: anotherPcCode);

        await issue(['--year']);

        expect((await lastLicense()).until, DateTime(2028, 6, 10));
      });

      test('should be refused for a PC with none, saying what to do', () async {
        expect(await issue(['--year'], pc: anotherPcCode), 1);

        expect(printed.last, contains('--until'));
        expect(issued().readAsStringSync(), isNot(contains(anotherPcCode)));
      });
    });

    test('should note each one, whatever the note has', () async {
      // Arrange — someone took the last line break off by hand.
      const note = 'Tienda "La Esquina", caja 1\nsegunda línea';
      await issue(['--trial', '--note', note]);
      final written = issued().readAsStringSync();
      issued().writeAsStringSync(written.trimRight());

      // Act
      await issue(['--year']);

      // Assert
      expect(
        issued().readAsStringSync(),
        'issued_at,pc,until,note\n'
        '${now.toUtc().toIso8601String().split('.').first}Z,'
        '$testPcCode,2027-03-25,'
        '"Tienda ""La Esquina"", caja 1\nsegunda línea"\n'
        '${now.toUtc().toIso8601String().split('.').first}Z,'
        '$testPcCode,2028-03-25,\n',
      );
    });

    test(
      'a row that cannot be read should refuse a year, not guess it',
      () async {
        issued().writeAsStringSync(
          'issued_at,pc,until,note\n,$testPcCode,ayer,\n',
        );

        expect(await issue(['--year']), 1);

        expect(printed.last, contains('--until'));
      },
    );

    test('should take exactly one term', () async {
      for (final term in [
        <String>[],
        ['--trial', '--year'],
        ['--trial', '--until', '2027-03-25'],
        ['--until'],
        ['--until', '2027-02-30'],
        ['--trial', '--what'],
      ]) {
        expect(await issue(term), 1, reason: '$term');
      }
      expect(issued().existsSync(), isFalse);
    });

    test('should refuse a code that is not one', () async {
      expect(await issue(['--trial'], pc: 'tienda'), 1);
      expect(await issue(['--trial'], pc: testPcCode.toLowerCase()), 1);
      expect(await run(['issue', '--trial']), 1);

      expect(issued().existsSync(), isFalse);
    });

    test('should refuse a folder with no key, or in a repository', () async {
      final empty = Directory('${home.path}/empty')..createSync();
      expect(await issue(['--trial', '--dir', empty.path]), 1);
      expect(printed.last, contains('private.key'));

      Directory('${folder.path}/.git').createSync();
      expect(await issue(['--trial']), 1);
      expect(printed.last, contains('git'));
    });

    test('a license that cannot be noted should not be given', () async {
      Directory(issued().path).createSync();

      expect(await issue(['--trial']), 1);

      expect(printed.join('\n'), isNot(contains('LIC1:')));
    });
  });

  test('BR-128: nothing it prints should have the private key', () async {
    // Arrange
    await run(['keys']);
    final secret = key().readAsStringSync().trim();
    const issueArguments = ['issue', '--pc', testPcCode];

    // Act — a good run and every refusal, with the key whole and damaged.
    await run(['keys']);
    await run([...issueArguments, '--trial']);
    await run(['issue', '--pc', 'tienda', '--trial']);
    final damaged = [
      '$secret!',
      secret.substring(0, 20),
      '${secret.substring(0, 20)}*${secret.substring(21)}',
    ];
    for (final text in damaged) {
      key().writeAsStringSync(text);
      expect(await run([...issueArguments, '--trial']), 1);
      expect(printed.last, contains('private.key'));
    }

    // Assert
    final all = printed.join('\n');
    expect(all, isNot(contains(secret.substring(0, 12))));
    expect(all, isNot(contains(secret.substring(24, 36))));
  });

  test('should say how it is used when it is told nothing it knows', () async {
    expect(await run([]), 1);
    expect(await run(['renew']), 1);

    expect(printed.last, contains('issue --pc'));
  });
}
