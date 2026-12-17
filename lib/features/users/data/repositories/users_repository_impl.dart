import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/credential_hasher.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/datasources/pin_check_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/repositories/base_repository.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/data/datasources/users_local_data_source.dart';
import 'package:licoreria_system/features/users/domain/entities/admin_with_recovery_code.dart';
import 'package:licoreria_system/features/users/domain/repositories/users_repository.dart';

/// Where plain PINs become hashes and stop existing — BR-111, BR-116.
///
/// The hasher makes and checks hashes; the datasource stores them and applies
/// the rules, raising the business errors (PR #5 review S7: a repository
/// re-propagates, it does not classify). This class joins the two: it hands the
/// datasource the hasher's check as a function, so a plain secret and a stored
/// hash never sit in the same layer above `data/`.
@LazySingleton(as: UsersRepository)
class UsersRepositoryImpl extends BaseRepository implements UsersRepository {
  const UsersRepositoryImpl(this._dataSource, this._pinCheck, this._hasher);

  final UsersLocalDataSource _dataSource;

  /// The PIN check sign-in shares with the purchase's authorization (BR-115).
  final PinCheckLocalDataSource _pinCheck;

  final CredentialHasher _hasher;

  @override
  Stream<List<User>> watchUsers() => distinctList(_dataSource.watchUsers());

  @override
  Future<Result<User, AppError>> findUser(String userId) =>
      guard(() => _dataSource.findUser(userId));

  @override
  Future<Result<User, AppError>> verifyPin({
    required String userId,
    required String pin,
  }) => guard(
    () => _pinCheck.checkPin(
      userId,
      matches: (stored) => _hasher.verify(pin, stored),
    ),
  );

  @override
  Future<Result<String, AppError>> issueFirstRecoveryCode() => guard(() async {
    await _dataSource.requireNoUsers();
    return CredentialHasher.formatRecoveryCode(_hasher.newRecoveryCode());
  });

  @override
  Future<Result<User, AppError>> createFirstAdmin({
    required String name,
    required String pin,
    required String recoveryCode,
  }) => guard(
    () async => _dataSource.insertFirstAdmin(
      name: name,
      pin: await _hasher.hash(pin),
      recovery: await _hasher.hash(recoveryCode),
    ),
  );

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
    final owner = await _dataSource.findAdminByRecoveryCode(
      matches: (stored) => _hasher.verify(recoveryCode, stored),
    );
    final nextCode = _hasher.newRecoveryCode();
    final admin = await _dataSource.updateAdminCredentials(
      owner.id,
      pin: await _hasher.hash(newPin),
      recovery: await _hasher.hash(nextCode),
    );
    return AdminWithRecoveryCode(
      admin: admin,
      recoveryCode: CredentialHasher.formatRecoveryCode(nextCode),
    );
  });
}
