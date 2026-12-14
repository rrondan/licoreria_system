import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/backup/constants/backup_strings.dart';
import 'package:licoreria_system/features/backup/data/datasources/backup_settings_data_source.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../support/fake_clock.dart';

class _MockPreferences extends Mock implements SharedPreferencesAsync {}

/// When this PC last copied to a stick — an app preference (prohibition 6).
void main() {
  late _MockPreferences preferences;
  late BackupSettingsDataSource dataSource;

  setUp(() {
    preferences = _MockPreferences();
    dataSource = BackupSettingsDataSource(preferences);
  });

  test('should read back what it saved', () async {
    // Arrange
    int? saved;
    when(() => preferences.setInt(any(), any())).thenAnswer((call) async {
      saved = call.positionalArguments.last as int;
    });
    when(() => preferences.getInt(any())).thenAnswer((_) async => saved);
    when(() => preferences.remove(any())).thenAnswer((_) async {});
    expect(await dataSource.lastUsbCopyAt(), isNull);

    // Act
    await dataSource.saveLastUsbCopy(tenAm);

    // Assert
    expect(await dataSource.lastUsbCopyAt(), tenAm);
  });

  test('BR-125: should keep a failure until a copy works', () async {
    // Arrange
    final saved = <String, Object>{};
    when(() => preferences.setString(any(), any())).thenAnswer((call) async {
      saved[call.positionalArguments.first as String] =
          call.positionalArguments.last as String;
    });
    when(() => preferences.getString(any())).thenAnswer(
      (call) async => saved[call.positionalArguments.single] as String?,
    );
    when(() => preferences.setInt(any(), any())).thenAnswer((_) async {});
    when(
      () => preferences.remove(any()),
    ).thenAnswer((call) async => saved.remove(call.positionalArguments.single));
    expect(await dataSource.usbFailure(), isNull);

    // Act & Assert
    await dataSource.saveUsbFailure('lleno');
    expect(await dataSource.usbFailure(), 'lleno');
    await dataSource.saveLastUsbCopy(tenAm);
    expect(await dataSource.usbFailure(), isNull);
  });

  test('ADR-0021: a date that cannot be read is not "never"', () {
    when(() => preferences.getInt(any())).thenThrow(Exception('io'));

    expect(
      dataSource.lastUsbCopyAt,
      throwsA(
        isA<PersistenceError>().having(
          (e) => e.message,
          'message',
          BackupStrings.settingsNotRead,
        ),
      ),
    );
  });
}
