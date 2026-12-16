import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/credential_hasher.dart';
import 'package:licoreria_system/core/auth/user_role.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/datasources/pin_check_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/data/datasources/users_local_data_source.dart';
import 'package:licoreria_system/features/users/data/repositories/users_repository_impl.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';

class _MockUsersLocalDataSource extends Mock implements UsersLocalDataSource {}

class _MockPinCheckLocalDataSource extends Mock
    implements PinCheckLocalDataSource {}

typedef _Matches = Future<bool> Function(HashedSecret);

Future<bool> _noMatch(HashedSecret stored) async => false;

/// The repository is where a plain PIN meets a stored hash. The hasher is the
/// real algorithm at a test cost, so these tests check real hashes.
///
/// Since the PR #5 review (S7) the rules and their errors live in the
/// datasource: the repository hands it the hasher's check and passes on what it
/// raises, unclassified.
void main() {
  late _MockUsersLocalDataSource dataSource;
  late _MockPinCheckLocalDataSource pinCheck;
  late CredentialHasher hasher;
  late UsersRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue((hash: '', salt: ''));
    registerFallbackValue(_noMatch);
  });

  setUp(() {
    dataSource = _MockUsersLocalDataSource();
    pinCheck = _MockPinCheckLocalDataSource();
    hasher = CredentialHasher.forTesting(iterations: 2);
    repository = UsersRepositoryImpl(dataSource, pinCheck, hasher);
  });

  group('verifyPin — BR-111', () {
    test('should hand the datasource a check that accepts the typed PIN '
        'only', () async {
      // Arrange
      _Matches? check;
      when(
        () => pinCheck.checkPin('user-admin', matches: any(named: 'matches')),
      ).thenAnswer((invocation) async {
        check = invocation.namedArguments[#matches] as _Matches;
        return buildUser();
      });

      // Act
      final result = await repository.verifyPin(
        userId: 'user-admin',
        pin: '1234',
      );

      // Assert
      expect(result.dataOrNull?.id, 'user-admin');
      expect(await check!(await hasher.hash('1234')), isTrue);
      expect(await check!(await hasher.hash('4321')), isFalse);
    });

    test('should pass on the datasource refusal as it is', () async {
      // Arrange
      const refusal = AppError.business(
        message: AppStrings.wrongPin,
        code: 'BR-111',
        context: 'checkPin',
      );
      when(() => pinCheck.checkPin(any(), matches: any(named: 'matches')))
          .thenThrow(refusal);

      // Act
      final result = await repository.verifyPin(userId: 'x', pin: '1234');

      // Assert
      expect(result.errorOrNull, refusal);
    });
  });

  test('BR-116: issueFirstRecoveryCode gives a formatted code and stores '
      'nothing', () async {
    // Arrange
    when(dataSource.requireNoUsers).thenAnswer((_) async {});

    // Act
    final result = await repository.issueFirstRecoveryCode();

    // Assert
    expect(
      result.dataOrNull,
      matches(RegExp(r'^[A-Z2-9]{4}-[A-Z2-9]{4}-[A-Z2-9]{4}$')),
    );
    verify(dataSource.requireNoUsers).called(1);
    verifyNoMoreInteractions(dataSource);
  });

  test('BR-116: createFirstAdmin stores hashes, never the PIN or the '
      'code', () async {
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
    final result = await repository.createFirstAdmin(
      name: 'Rosa',
      pin: '1234',
      recoveryCode: 'ABCDEFGH2345',
    );

    // Assert
    expect(result.dataOrNull, buildUser());
    expect(storedPin!.hash, isNot(contains('1234')));
    expect(await hasher.verify('1234', storedPin!), isTrue);
    expect(storedRecovery!.hash, isNot(contains('ABCD')));
    expect(await hasher.verify('ABCDEFGH2345', storedRecovery!), isTrue);
  });

  group('recoverAdminPin — BR-116', () {
    test(
      'should set the new PIN and issue a new code when the code matches',
      () async {
        // Arrange
        final recovery = await hasher.hash('RECUPERA2345');
        when(
          () => dataSource.findAdminByRecoveryCode(
            matches: any(named: 'matches'),
          ),
        ).thenAnswer((invocation) async {
          final check = invocation.namedArguments[#matches] as _Matches;
          expect(await check(recovery), isTrue);
          return buildUser();
        });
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
          await hasher.verify(
            issued.recoveryCode.replaceAll('-', ''),
            newRecovery!,
          ),
          isTrue,
        );
      },
    );

    test(
      'should pass on a code that matches nobody and change nothing',
      () async {
        // Arrange
        when(
          () => dataSource.findAdminByRecoveryCode(
            matches: any(named: 'matches'),
          ),
        ).thenThrow(
          const AppError.business(
            message: UsersStrings.wrongRecoveryCode,
            code: 'BR-116',
            context: 'findAdminByRecoveryCode',
          ),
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
      },
    );
  });

  test('changePin should store a fresh hash of the new PIN', () async {
    // Arrange
    HashedSecret? stored;
    when(() => dataSource.updatePin('user-admin', any()))
        .thenAnswer((invocation) async {
          stored = invocation.positionalArguments[1] as HashedSecret;
        });

    // Act
    await repository.changePin(userId: 'user-admin', pin: '2468');

    // Assert
    expect(await hasher.verify('2468', stored!), isTrue);
  });

  test('findUser should return the datasource user', () async {
    // Arrange
    when(() => dataSource.findUser('user-admin'))
        .thenAnswer((_) async => buildUser());

    // Act
    final result = await repository.findUser('user-admin');

    // Assert
    expect(result.dataOrNull?.name, 'Rosa');
  });
}
