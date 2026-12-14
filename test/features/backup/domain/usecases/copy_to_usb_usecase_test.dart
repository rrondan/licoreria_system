import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/backup/domain/usecases/copy_to_usb_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/backup_fixtures.dart';
import '../../../../support/backup_mocks.dart';
import '../../../../support/user_fixtures.dart';

void main() {
  late MockBackupRepository repository;

  setUp(() {
    repository = MockBackupRepository();
    when(repository.makeCopy).thenAnswer((_) async => const Success(null));
    when(() => repository.copyToUsb(newStick))
        .thenAnswer((_) async => const Success(null));
  });

  test('BR-124: should make a fresh copy before taking it away', () async {
    final result = await CopyToUsbUseCase(repository, signedInAdmin())(
      newStick,
    );

    expect(result.errorOrNull, isNull);
    verifyInOrder([
      () => repository.makeCopy(),
      () => repository.copyToUsb(newStick),
    ]);
  });

  test('BR-124: should not take an old copy away when the fresh one '
      'fails', () async {
    // Arrange
    const failure = AppError.persistence(
      message: 'lleno',
      code: null,
      context: null,
    );
    when(repository.makeCopy).thenAnswer((_) async => const Error(failure));

    // Act
    final result = await CopyToUsbUseCase(repository, signedInAdmin())(
      newStick,
    );

    // Assert
    expect(result.errorOrNull, failure);
    verifyNever(() => repository.copyToUsb(newStick));
  });

  test('BR-126: should refuse the assistant', () async {
    final result = await CopyToUsbUseCase(repository, signedInAssistant())(
      newStick,
    );

    expect(result.errorOrNull?.code, 'BR-113');
    verifyNever(repository.makeCopy);
  });
}
