import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/license/license_build.dart';
import 'package:licoreria_system/features/license/data/repositories/license_repository_impl.dart';
import 'package:licoreria_system/features/license/domain/entities/loaded_license.dart';
import 'package:licoreria_system/features/license/domain/entities/stored_license.dart';
import 'package:licoreria_system/features/license/domain/usecases/load_license_usecase.dart';

import '../../../../support/backup_mocks.dart';
import '../../../../support/fake_clock.dart';
import '../../../../support/license_fixtures.dart';
import '../../../../support/license_mocks.dart';

/// Over the real repository, so that "changes nothing" is about the file.
void main() {
  late TestKeys keys;
  late FakeLicenseFile file;
  late FakePcCodeReader pcCode;
  late LoadLicenseUseCase load;

  setUpAll(() async => keys = await TestKeys.generate());

  setUp(() {
    final build = LicenseBuild(
      isRelease: false,
      isDemo: false,
      testPcCode: '',
      testPublicKey: keys.publicKey,
    );
    file = FakeLicenseFile();
    pcCode = FakePcCodeReader();
    load = LoadLicenseUseCase(
      LicenseRepositoryImpl(
        file,
        pcCode,
        FakeLicenseDatabase(),
        build,
        FakeClock(),
        MockAppLogger(),
      ),
      build,
    );
  });

  /// [text] refused with [message], and the file as it was.
  Future<AppError> refusalOf(String text, String message) async {
    final kept = file.stored = StoredLicense(
      text: await keys.issue(buildLicense(issuedAt: DateTime(2026, 12, 5))),
      days: null,
    );

    final error = (await load(text)).errorOrNull;

    expect(error?.message, message);
    expect(file.stored, kept);
    expect(file.writes, 0);
    return error!;
  }

  test('BR-128: a good license should be kept', () async {
    final text = await keys.issue(buildLicense());

    final result = await load(text);

    expect(
      result.dataOrNull,
      LoadedLicense(until: DateTime(2027, 3), hasEnded: false),
    );
    expect(file.stored?.text, text);
  });

  test('BR-128: spaces and line breaks of a message should not '
      'matter', () async {
    final text = await keys.issue(buildLicense());
    final [prefix, payload, signature] = text.split(':');

    final result = await load(
      '\r\n $prefix: ${payload.substring(0, 20)}\n'
      '${payload.substring(20)}\t:\u00a0$signature \n',
    );

    expect(result.errorOrNull, isNull);
    expect(file.stored?.text, text);
  });

  test('BR-128: nothing pasted should be said', () async {
    expect(
      await refusalOf(' \n ', 'Pega la licencia.'),
      isA<ValidationError>(),
    );
  });

  test('BR-128: half a license should be told from a bad one', () async {
    final text = await keys.issue(buildLicense());

    expect(
      await refusalOf(
        text.substring(0, 60),
        'Eso no es una licencia completa. Copia todo el mensaje, desde LIC1 '
        'hasta el final.',
      ),
      isA<ValidationError>(),
    );
  });

  test('BR-128: one that the developer did not sign should be refused, even '
      'if it is of another PC', () async {
    final stranger = await TestKeys.generate();
    const message =
        'Esta licencia no es válida. Pide que te la envíen otra vez.';

    expect(
      await refusalOf(await stranger.issue(buildLicense()), message),
      isA<BusinessError>(),
    );
    await refusalOf(
      await stranger.issue(buildLicense(pc: anotherPcCode)),
      message,
    );
  });

  test('BR-128: one of another PC should be refused with its code, before '
      'its date is looked at', () async {
    await refusalOf(
      await keys.issue(buildLicense(pc: anotherPcCode)),
      'Esta licencia es de otra computadora, con código ABCD-EFGH-JKLM-NPQR. '
      'Envía el código de esta.',
    );
  });

  test('BR-128: one issued before the one kept should be refused', () async {
    await refusalOf(
      await keys.issue(buildLicense()),
      'Esta licencia es anterior a la que ya tienes. Se queda la actual.',
    );
  });

  test('BR-128: with no code of the PC, it should say so and keep '
      'nothing', () async {
    const failure = AppError.persistence(
      message: 'sin código',
      code: null,
      context: null,
    );
    pcCode.failure = failure;

    final result = await load(await keys.issue(buildLicense()));

    expect(result.errorOrNull, failure);
    expect(file.stored, isNull);
  });
}
