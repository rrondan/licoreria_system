import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/printing/domain/repositories/printer_repository.dart';

/// Picks the printer every receipt goes to, by its Windows name — F10 step 2.
///
/// Reserved for the administrator (BR-110, BR-113). The menu and the route
/// hide the screen from the assistant; this is the line behind them, as the
/// catalog and the users have (PR #12 review, 10).
@injectable
class SelectPrinterUseCase implements UseCase<void, String> {
  const SelectPrinterUseCase(this._printer, this._currentUser);

  final PrinterRepository _printer;
  final CurrentUser _currentUser;

  @override
  Future<Result<void, AppError>> call(String params) async {
    final refused = _currentUser.deny(
      Permission.configurePrinter,
      context: 'SelectPrinterUseCase',
    );
    if (refused != null) return Error(refused);

    return _printer.selectPrinter(params);
  }
}
