import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/printing/domain/repositories/printer_repository.dart';

/// Prints the test page on the printer in use — F10 step 3.
///
/// Reserved for the administrator, as picking the printer is (BR-110,
/// BR-113; PR #12 review, 10).
@injectable
class PrintTestPageUseCase implements UseCase<void, NoParams> {
  const PrintTestPageUseCase(this._printer, this._currentUser);

  final PrinterRepository _printer;
  final CurrentUser _currentUser;

  @override
  Future<Result<void, AppError>> call(NoParams params) async {
    final refused = _currentUser.deny(
      Permission.configurePrinter,
      context: 'PrintTestPageUseCase',
    );
    if (refused != null) return Error(refused);

    return _printer.printTestPage();
  }
}
