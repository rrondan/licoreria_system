import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/backup/domain/repositories/backup_repository.dart';

/// "Copiar ahora" — BR-126: the administrator's. The automatic copies are
/// nobody's: `AutomaticBackup` makes them whoever is signed in.
@injectable
class MakeBackupUseCase implements UseCase<void, NoParams> {
  const MakeBackupUseCase(this._backups, this._currentUser);

  final BackupRepository _backups;
  final CurrentUser _currentUser;

  @override
  Future<Result<void, AppError>> call(NoParams params) async {
    final refused = _currentUser.deny(
      Permission.manageBackups,
      context: 'MakeBackupUseCase',
    );
    if (refused != null) return Error(refused);

    return _backups.makeCopy();
  }
}
