import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/store/data/repositories/store_repository_impl.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/store_fixtures.dart';
import '../../../../support/store_mocks.dart';

void main() {
  late MockStoreLocalDataSource dataSource;
  late StoreRepositoryImpl repository;

  setUp(() {
    dataSource = MockStoreLocalDataSource();
    repository = StoreRepositoryImpl(dataSource);
  });

  test('ADR-0033: should not repeat the same settings', () async {
    // Arrange
    when(dataSource.watchSettings).thenAnswer(
      (_) => Stream.fromIterable([
        buildStoreSettings(),
        buildStoreSettings(),
        buildStoreSettings(store: buildStore()),
      ]),
    );

    // Act / Assert
    expect(await repository.watchSettings().toList(), [
      buildStoreSettings(),
      buildStoreSettings(store: buildStore()),
    ]);
  });

  test('should pass on the refusal of the datasource', () async {
    // Arrange
    const refusal = AppError.business(
      message: 'No.',
      code: 'BR-11',
      context: 'saveStore',
    );
    when(() => dataSource.saveStore(buildStore(), isFirstRun: false))
        .thenThrow(refusal);

    // Act
    final result = await repository.saveStore(buildStore(), isFirstRun: false);

    // Assert
    expect(result.errorOrNull, refusal);
  });
}
