import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/user_role.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/data/datasources/users_local_data_source.dart';
import 'package:licoreria_system/features/users/data/repositories/users_repository_impl.dart';
import 'package:licoreria_system/features/users/data/security/credential_hasher.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';

class _MockUsersLocalDataSource extends Mock implements UsersLocalDataSource {}

/// The repository is where a plain PIN meets a stored hash. The hasher is the
/// real algorithm at a test cost, so these tests check real hashes.
void main() {
  late _MockUsersLocalDataSource dataSource;
  late CredentialHasher hasher;
  late UsersRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue((hash: '', salt: ''));
  });

  setUp(() {
    dataSource = _MockUsersLocalDataSource();
    hasher = CredentialHasher.forTesting(iterations: 2);
    repository = UsersRepositoryImpl(dataSource, hasher);
  });

  group('verifyPin — BR-111', () {
    Future<void> storeUser({bool isActive = true}) async {
      final pin = await hasher.hash('1234');
      when(() => dataSource.findCredentials('user-admin')).thenAnswer(
        (_) async => (
          user: buildUser(isActive: isActive),
          pin: pin,
          recovery: null,
        ),
      );
    }

    test('should return the user for the right PIN', () async {
      // Arrange
      await storeUser();

      // Act
      final result = await repository.verifyPin(userId: 'user-admin', pin: '1234');

      // Assert
      expect(result.dataOrNull?.id, 'user-admin');
    });

    test('should refuse a wrong PIN', () async {
      // Arrange
      await storeUser();

      // Act
      final result = await repository.verifyPin(userId: 'user-admin', pin: '4321');

      // Assert
      expect(result.errorOrNull?.message, UsersStrings.wrongPin);
    });

    test('should refuse an unknown user exactly as it refuses a wrong PIN',
        () async {
      // Arrange
      when(
        () => dataSource.findCredentials('ghost'),
      ).thenAnswer((_) async => null);

      // Act
      final result = await repository.verifyPin(userId: 'ghost', pin: '1234');

      // Assert
      expect(result.errorOrNull?.message, UsersStrings.wrongPin);
    });

    test('should refuse a deactivated user even with the right PIN', () async {
      // Arrange
      await storeUser(isActive: false);

      // Act
      final result = await repository.verifyPin(userId: 'user-admin', pin: '1234');

      // Assert
      expect(result.errorOrNull?.message, UsersStrings.userInactive);
    });
  });

  test('BR-116: createFirstAdmin stores hashes, never the PIN or the code, and '
      'returns the code formatted', () async {
    // Arrange
    HashedSecret? storedPin;
    HashedSecret? storedRecovery;
    when(
      () => dataSource.insertFirstAdmin(
        name: 'Rosa',
        pin: any(named: 'pin'),
        recovery: any(named: 'recovery'),
      ),
    ).thenAnswer((invocation) async {
      storedPin = invocation.namedArguments[#pin] as HashedSecret;
      storedRecovery = invocation.namedArguments[#recovery] as HashedSecret;
      return buildUser();
    });

    // Act
    final result = await repository.createFirstAdmin(name: 'Rosa', pin: '1234');

    // Assert
    final code = result.dataOrNull!.recoveryCode;
    expect(code, matches(RegExp(r'^[A-Z2-9]{4}-[A-Z2-9]{4}-[A-Z2-9]{4}$')));
    expect(storedPin!.hash, isNot(contains('1234')));
    expect(await hasher.verify('1234', storedPin!), isTrue);
    expect(
      await hasher.verify(code.replaceAll('-', ''), storedRecovery!),
      isTrue,
    );
  });

  group('recoverAdminPin — BR-116', () {
    test('should set the new PIN and issue a new code when the code matches',
        () async {
      // Arrange
      final recovery = await hasher.hash('RECUPERA2345');
      when(() => dataSource.findAdminsWithRecovery()).thenAnswer(
        (_) async => [
          (user: buildUser(), pin: await hasher.hash('1234'), recovery: recovery),
        ],
      );
      HashedSecret? newPin;
      HashedSecret? newRecovery;
      when(
        () => dataSource.updateAdminCredentials(
          'user-admin',
          pin: any(named: 'pin'),
          recovery: any(named: 'recovery'),
        ),
      ).thenAnswer((invocation) async {
        newPin = invocation.namedArguments[#pin] as HashedSecret;
        newRecovery = invocation.namedArguments[#recovery] as HashedSecret;
        return buildUser();
      });

      // Act
      final result = await repository.recoverAdminPin(
        recoveryCode: 'RECUPERA2345',
        newPin: '4321',
      );

      // Assert
      final issued = result.dataOrNull!;
      expect(issued.admin.role, UserRole.admin);
      expect(await hasher.verify('4321', newPin!), isTrue);
      // The old code stops working: the new pair verifies the new code only.
      expect(await hasher.verify('RECUPERA2345', newRecovery!), isFalse);
      expect(
        await hasher.verify(issued.recoveryCode.replaceAll('-', ''), newRecovery!),
        isTrue,
      );
    });

    test('should refuse a code that matches no administrator', () async {
      // Arrange
      when(() => dataSource.findAdminsWithRecovery()).thenAnswer(
        (_) async => [
          (
            user: buildUser(),
            pin: await hasher.hash('1234'),
            recovery: await hasher.hash('RECUPERA2345'),
          ),
        ],
      );

      // Act
      final result = await repository.recoverAdminPin(
        recoveryCode: 'WRONGCODE234',
        newPin: '4321',
      );

      // Assert
      expect(result.errorOrNull?.message, UsersStrings.wrongRecoveryCode);
      verifyNever(
        () => dataSource.updateAdminCredentials(
          any(),
          pin: any(named: 'pin'),
          recovery: any(named: 'recovery'),
        ),
      );
    });
  });

  test('changePin should store a fresh hash of the new PIN', () async {
    // Arrange
    HashedSecret? stored;
    when(() => dataSource.updatePin('user-admin', any())).thenAnswer((
      invocation,
    ) async {
      stored = invocation.positionalArguments[1] as HashedSecret;
    });

    // Act
    await repository.changePin(userId: 'user-admin', pin: '2468');

    // Assert
    expect(await hasher.verify('2468', stored!), isTrue);
  });
}
