import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/backup/domain/entities/usb_drive.dart';
import 'package:licoreria_system/features/backup/domain/repositories/backup_repository.dart';

/// "Copiar a USB" — BR-124: a fresh copy first, so the stick never takes away
/// this morning's. If that one fails, nothing goes to the stick.
@injectable
class CopyToUsbUseCase implements UseCase<void, UsbDrive> {
  const CopyToUsbUseCase(this._backups, this._currentUser);

  final BackupRepository _backups;
  final CurrentUser _currentUser;

  @override
  Future<Result<void, AppError>> call(UsbDrive params) async {
    final refused = _currentUser.deny(
      Permission.manageBackups,
      context: 'CopyToUsbUseCase',
    );
    if (refused != null) return Error(refused);

    if (await _backups.makeCopy() case Error(:final error)) {
      return Error(error);
    }
    return _backups.copyToUsb(params);
  }
}
