import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/administrator_pin.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/entities/handed_returnable.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_document_type.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_line.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_line_draft.dart';
import 'package:licoreria_system/features/purchases/domain/entities/recorded_purchase.dart';
import 'package:licoreria_system/features/purchases/domain/repositories/purchases_repository.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/purchase_cost_rules.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/purchase_input_rules.dart';

part 'record_purchase_usecase.freezed.dart';

/// Checks a purchase before it reaches the transaction — F5 step 4, BR-115.
///
/// **Who.** The administrator records on her own. The assistant records only
/// with an [AdministratorAuthorization], which only the administrator's right
/// PIN produces; her id is stored as who authorized. Anyone else is refused.
/// Whether she is still an active administrator is checked again inside the
/// transaction.
///
/// **What.** At least one line, each with a packaging, 1 to 999,999 packs and a
/// cost per pack up to `Money.maxCentimos` (S/ 0.00 included), and no subtotal
/// or total over it. The screen shows the same rules under each field; they are
/// checked here as well because a caller may skip the screen.
///
/// **The empties handed to the supplier** (BR-32, BR-33). Each count from 0 to
/// what its row says the lines carried, and each returnable once. Whether the
/// lines carry exactly those rows is the transaction's to check, against the
/// links as they are then (BR-06).
///
/// **The document.** Its number is trimmed, and stored only with a document
/// type; its length is the field's to hold, not this check's (BR-119).
@injectable
class RecordPurchaseUseCase
    implements UseCase<RecordedPurchase, RecordPurchaseParams> {
  const RecordPurchaseUseCase(this._repository, this._currentUser);

  final PurchasesRepository _repository;
  final CurrentUser _currentUser;

  static const String _context = 'RecordPurchaseUseCase';

  @override
  Future<Result<RecordedPurchase, AppError>> call(
    RecordPurchaseParams params,
  ) async {
    final user = _currentUser.value;
    final authorization = params.authorization;
    if (user == null || (!user.isAdmin && authorization == null)) {
      return const Error(
        AppError.business(
          message: PurchasesStrings.needsAdministrator,
          code: 'BR-115',
          context: _context,
        ),
      );
    }

    final lines = <PurchaseLine>[];
    var total = 0;
    if (params.lines.isEmpty) {
      return Error(_invalid(PurchasesStrings.emptyPurchase, 'lines'));
    }
    for (final draft in params.lines) {
      final packaging = draft.packaging;
      final packs = draft.packs;
      final cost = draft.costPerPack;
      final message =
          PurchaseInputRules.packaging(packaging) ??
          PurchaseInputRules.packs(packs) ??
          PurchaseInputRules.cost(cost);
      if (message != null) return Error(_invalid(message, 'line'));
      final subtotal = PurchaseCostRules.subtotal(
        packs: packs!,
        costPerPack: cost!,
      );
      if (subtotal > Money.maxCentimos) {
        return Error(_invalid(PurchasesStrings.subtotalTooLarge, 'subtotal'));
      }
      total += subtotal;
      lines.add(
        PurchaseLine(
          productId: draft.product.id,
          packagingId: packaging!.id,
          factor: packaging.factor,
          packs: packs,
          costPerPack: cost,
        ),
      );
    }
    if (total > Money.maxCentimos) {
      return Error(_invalid(PurchasesStrings.totalTooLarge, 'total'));
    }

    final handedRefusal = _checkHanded(params.handedReturnables);
    if (handedRefusal != null) return Error(handedRefusal);

    final number = params.documentNumber.trim();
    return _repository.recordPurchase(
      lines: lines,
      documentType: params.documentType,
      documentNumber:
          params.documentType == PurchaseDocumentType.none || number.isEmpty
          ? null
          : number,
      userId: user.id,
      authorizedByUserId: user.isAdmin ? null : authorization!.administratorId,
      supplierId: params.supplierId,
      handedReturnables: params.handedReturnables,
    );
  }

  /// BR-33: each count from 0 to what the lines carried, and each returnable
  /// once. Only a caller that skipped the screen sends a count below 0 or a
  /// returnable twice: the field takes digits only, and the screen lists each
  /// returnable once.
  static AppError? _checkHanded(List<HandedReturnable> rows) {
    final seen = <String>{};
    for (final row in rows) {
      if (row.count < 0 || !seen.add(row.returnableProductId)) {
        return _invalid(PurchasesStrings.handedChanged, 'handedReturnables');
      }
      if (row.count > row.carried) {
        return _invalid(
          AppStrings.replace(PurchasesStrings.handedOverCarried, {
            'count': Money.formatQuantity(row.carried),
          }),
          'handedReturnables',
        );
      }
    }
    return null;
  }

  static AppError _invalid(String message, String code) =>
      AppError.validation(message: message, code: code, context: _context);
}

@freezed
sealed class RecordPurchaseParams with _$RecordPurchaseParams {
  const factory RecordPurchaseParams({
    required List<PurchaseLineDraft> lines,
    required PurchaseDocumentType documentType,

    /// As typed; trimmed here.
    required String documentNumber,

    /// The administrator's, when an assistant records; null otherwise.
    required AdministratorAuthorization? authorization,

    /// The supplier chosen, or null for "Sin proveedor" (BR-127). Whether it
    /// is still there is checked inside the transaction.
    required String? supplierId,

    /// Every row of "Envases entregados al proveedor" the screen showed, those
    /// at 0 included; empty when the lines carry no returnable (BR-32). The
    /// transaction checks them against the links as they are then.
    required List<HandedReturnable> handedReturnables,
  }) = _RecordPurchaseParams;
}
