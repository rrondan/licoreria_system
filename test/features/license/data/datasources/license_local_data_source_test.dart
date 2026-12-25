import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/license/data/datasources/license_local_data_source.dart';

import '../../../../support/test_database.dart';

void main() {
  late AppDatabase database;
  late LicenseLocalDataSource dataSource;

  setUp(() {
    database = openTestDatabase();
    dataSource = LicenseLocalDataSource(database);
  });

  test('BR-10, BR-128: with no store the day should start at 05:00', () async {
    addTearDown(database.close);

    expect(await dataSource.cutoffMinutes(), 300);
  });

  test('BR-128: a cutoff that cannot be read should be a failure', () async {
    await database.customStatement('DROP TABLE store');
    addTearDown(database.close);

    await expectLater(dataSource.cutoffMinutes(), throwsA(isA<AppError>()));
  });
}
