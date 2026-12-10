import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/repositories/base_repository.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/data/datasources/users_local_data_source.dart';
import 'package:licoreria_system/features/users/data/security/credential_hasher.dart';
import 'package:licoreria_system/features/users/domain/entities/admin_with_recovery_code.dart';
import 'package:licoreria_system/features/users/domain/repositories/users_repository.dart';

/// Where plain PINs become hashes and stop existing — BR-111, BR-116.
///
/// The datasource stores hashes; the hasher makes and checks them; this class is
/// the only one that sees both a plain secret and a stored hash, and it returns
/// neither.
@LazySingleton(as: UsersRepository)
class UsersRepositoryImpl extends BaseRepository implements UsersRepository {
  const UsersRepositoryImpl(this._dataSource, this._hasher);

  final UsersLocalDataSource _dataSource;
  final CredentialHasher _hasher;

  @override
  Stream<List<User>> watchUsers() => distinctList(_dataSource.watchUsers());

  @override
  Future<Result<User, AppError>> verifyPin({
    required String userId,
    required String pin,
  }) => guard(() async {
    final stored = await _dataSource.findCredentials(userId);
    // An unknown user and a wrong PIN read the same: the screen picked the user
    // from a list, so the only way to reach "unknown" is a stale list.
    if (stored == null || !await _hasher.verify(pin, stored.pin)) {
      throw const AppError.business(
        message: UsersStrings.wrongPin,
        code: 'BR-111',
        context: 'verifyPin',
      );
    }
    if (!stored.user.isActive) {
      throw const AppError.business(
        message: UsersStrings.userInactive,
        code: 'BR-111',
        context: 'verifyPin',
      );
    }
    return stored.user;
  });

  @override
  Future<Result<AdminWithRecoveryCode, AppError>> createFirstAdmin({
    required String name,
    required String pin,
  }) => guard(() async {
    final code = _hasher.newRecoveryCode();
    final admin = await _dataSource.insertFirstAdmin(
      name: name,
      pin: await _hasher.hash(pin),
      recovery: await _hasher.hash(code),
    );
    return AdminWithRecoveryCode(
      admin: admin,
      recoveryCode: CredentialHasher.formatRecoveryCode(code),
    );
  });

  @override
  Future<Result<User, AppError>> createAssistant({
    required String name,
    required String pin,
  }) => guard(
    () async =>
        _dataSource.insertAssistant(name: name, pin: await _hasher.hash(pin)),
  );

  @override
  Future<Result<void, AppError>> changePin({
    required String userId,
    required String pin,
  }) =>
      guard(() async => _dataSource.updatePin(userId, await _hasher.hash(pin)));

  @override
  Future<Result<void, AppError>> setUserActive({
    required String userId,
    required bool isActive,
  }) => guard(() => _dataSource.setActive(userId, isActive: isActive));

  @override
  Future<Result<AdminWithRecoveryCode, AppError>> recoverAdminPin({
    required String recoveryCode,
    required String newPin,
  }) => guard(() async {
    final admins = await _dataSource.findAdminsWithRecovery();
    StoredCredentials? owner;
    for (final admin in admins) {
      final recovery = admin.recovery;
      if (recovery != null && await _hasher.verify(recoveryCode, recovery)) {
        owner = admin;
        break;
      }
    }
    if (owner == null) {
      throw const AppError.business(
        message: UsersStrings.wrongRecoveryCode,
        code: 'BR-116',
        context: 'recoverAdminPin',
      );
    }

    final nextCode = _hasher.newRecoveryCode();
    final admin = await _dataSource.updateAdminCredentials(
      owner.user.id,
      pin: await _hasher.hash(newPin),
      recovery: await _hasher.hash(nextCode),
    );
    return AdminWithRecoveryCode(
      admin: admin,
      recoveryCode: CredentialHasher.formatRecoveryCode(nextCode),
    );
  });
}
