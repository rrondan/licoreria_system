import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/backup/domain/usecases/make_backup_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/backup_mocks.dart';
import '../../../../support/user_fixtures.dart';

void main() {
  late MockBackupRepository repository;

  setUp(() {
    repository = MockBackupRepository();
    when(repository.makeCopy).thenAnswer((_) async => const Success(null));
  });

  test('BR-126: should copy for the administrator', () async {
    final useCase = MakeBackupUseCase(repository, signedInAdmin());

    final result = await useCase(const NoParams());

    expect(result.errorOrNull, isNull);
    verify(repository.makeCopy).called(1);
  });

  test('BR-126: should refuse the assistant', () async {
    final useCase = MakeBackupUseCase(repository, signedInAssistant());

    final result = await useCase(const NoParams());

    expect(result.errorOrNull?.code, 'BR-113');
    verifyNever(repository.makeCopy);
  });
}
