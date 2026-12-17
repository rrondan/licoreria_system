import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/ruc/ruc_rules.dart';
import 'package:licoreria_system/core/store/store_presence.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/store/domain/entities/store.dart';
import 'package:licoreria_system/features/store/domain/repositories/store_repository.dart';
import 'package:licoreria_system/features/store/domain/usecases/store_input_rules.dart';

/// Captures the store's data on first run, or corrects it — BR-121.
///
/// On first run nobody is signed in, because there is nobody yet. Afterwards it
/// takes the administrator (BR-110); that nobody signed in really means a first
/// run is checked inside the transaction.
@injectable
class SaveStoreUseCase implements UseCase<void, Store> {
  const SaveStoreUseCase(this._repository, this._currentUser, this._presence);

  final StoreRepository _repository;
  final CurrentUser _currentUser;
  final StorePresence _presence;

  static const String _context = 'SaveStoreUseCase';

  @override
  Future<Result<void, AppError>> call(Store store) async {
    final isFirstRun = !_currentUser.isSignedIn;
    final refusal =
        (isFirstRun
            ? null
            : _currentUser.deny(Permission.editStore, context: _context)) ??
        StoreInputRules.tradeName(store.tradeName, context: _context) ??
        RucRules.ruc(store.ruc, context: _context) ??
        StoreInputRules.address(store.address, context: _context) ??
        StoreInputRules.cutoff(store.cutoffHour, context: _context);
    if (refusal != null) return Error(refusal);

    final saved = await _repository.saveStore(
      store.copyWith(
        tradeName: store.tradeName.trim(),
        ruc: store.ruc.trim(),
        address: store.address.trim(),
        phone: StoreInputRules.optional(store.phone),
        receiptFooter: StoreInputRules.optional(store.receiptFooter),
      ),
      isFirstRun: isFirstRun,
    );
    if (saved is Success) _presence.isSetUp = true;
    return saved;
  }
}
