import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/credential_hasher.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/datasources/pin_check_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/repositories/base_repository.dart';
import 'package:licoreria_system/core/utils/result.dart';

part 'administrator_pin.freezed.dart';

/// The administrator typed her PIN so the assistant can record **one** purchase
/// — BR-115.
///
/// **Only a right PIN makes one.** Its constructor is private to this library,
/// and the only code here that calls it is [AdministratorPin.authorize], after
/// the PIN check sign-in runs. A use case that receives one therefore knows the
/// PIN was typed; a caller cannot build one to skip it.
///
/// It has no time limit (the purchase is written calmly, F5): the screen that
/// holds it drops it when the purchase is discarded, recorded and left, or the
/// user changes.
///
/// One case, so no `when` or `map` is generated: their callbacks would be named
/// after the private constructor.
@Freezed(map: FreezedMapOptions.none, when: FreezedWhenOptions.none)
sealed class AdministratorAuthorization with _$AdministratorAuthorization {
  const factory AdministratorAuthorization._granted({
    /// Who authorized: stored as the purchase's `authorized_by_user_id`.
    required String administratorId,

    /// Shown under the purchase's title: "Autorizada por {name}".
    required String administratorName,
  }) = _AdministratorAuthorization;

  /// For a test that needs one without a database. Never in `lib/`.
  @visibleForTesting
  factory AdministratorAuthorization.forTesting({
    String administratorId = 'user-admin',
    String administratorName = 'Rosa',
  }) => AdministratorAuthorization._granted(
    administratorId: administratorId,
    administratorName: administratorName,
  );
}

/// Asks the administrator for her PIN on behalf of someone else — BR-115.
///
/// The check is sign-in's own (`PinCheckLocalDataSource`, BR-111): a wrong PIN
/// counts towards **her** BR-117 wait, a waiting administrator is told how
/// long, and a right one puts her count back to zero. Two copies of the wait
/// would drift, which is why both live in `core/`.
@lazySingleton
class AdministratorPin extends BaseRepository {
  const AdministratorPin(this._pinCheck, this._hasher);

  final PinCheckLocalDataSource _pinCheck;
  final CredentialHasher _hasher;

  /// The administrator to ask for. INV-24 always keeps one active.
  Future<Result<User, AppError>> activeAdministrator() =>
      guard(_pinCheck.activeAdministrator);

  /// An authorization from [administratorId], if [pin] is hers and she is an
  /// active administrator.
  Future<Result<AdministratorAuthorization, AppError>> authorize({
    required String administratorId,
    required String pin,
  }) => guard(() async {
    final user = await _pinCheck.checkPin(
      administratorId,
      matches: (stored) => _hasher.verify(pin, stored),
    );
    if (!user.isAdmin) {
      throw const AppError.business(
        message: AppStrings.needsAdministrator,
        code: 'BR-115',
        context: 'authorize',
      );
    }
    return AdministratorAuthorization._granted(
      administratorId: user.id,
      administratorName: user.name,
    );
  });
}
