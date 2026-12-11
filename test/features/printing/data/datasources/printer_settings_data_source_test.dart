import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/printing/data/datasources/printer_settings_data_source.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockPreferences extends Mock implements SharedPreferencesAsync {}

/// The selected printer — an app preference (prohibition 6).
void main() {
  late _MockPreferences preferences;
  late PrinterSettingsDataSource dataSource;

  setUp(() {
    preferences = _MockPreferences();
    dataSource = PrinterSettingsDataSource(preferences);
  });

  test('should read the printer back', () async {
    when(() => preferences.getString(any())).thenAnswer((_) async => 'EPSON');
    expect(await dataSource.selectedPrinter(), 'EPSON');
  });

  test('should keep the printer she picked', () async {
    // Arrange
    when(() => preferences.setString(any(), any())).thenAnswer((_) async {});

    // Act
    await dataSource.selectPrinter('EPSON');

    // Assert
    verify(() => preferences.setString(any(), 'EPSON')).called(1);
  });

  test('BR-90: with no printer picked, a print is refused and waits', () {
    when(() => preferences.getString(any())).thenAnswer((_) async => null);
    expect(dataSource.requireSelectedPrinter, throwsA(isA<HardwareError>()));
  });

  test('a plugin failure should become an AppError', () {
    when(() => preferences.setString(any(), any())).thenThrow(Exception('io'));
    expect(
      () => dataSource.selectPrinter('EPSON'),
      throwsA(isA<PersistenceError>()),
    );
  });
}
