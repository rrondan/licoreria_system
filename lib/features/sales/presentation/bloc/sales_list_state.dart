part of 'sales_list_bloc.dart';

/// A void refused because the drawer had less cash than its refund (BR-77):
/// what she submitted, so the dialog can open again with her reason in it
/// and let her confirm (PR #11 review, suggestion 5).
typedef VoidRetry = ({Sale sale, String reason});

@freezed
sealed class SalesListState with _$SalesListState {
  const factory SalesListState.loading() = SalesListLoading;

  const factory SalesListState.failed(String message) = SalesListFailed;

  const factory SalesListState.ready({
    /// `null` with no session open.
    required SessionSales? sessionSales,

    /// Who is looking, and whether their role may void someone else's sale
    /// (BR-110). Part of the state, so the button and its reason follow
    /// from it (PR #11 review, suggestion 9). `null` with nobody signed in.
    required String? userId,
    required bool mayVoidOthers,

    /// `null` until the session has been read once.
    SellingStatus? sellingStatus,

    /// `null` until it has been read: the dialog then suggests no number.
    BoletaBook? boletaBook,
    @Default('') String query,

    /// The sale the detail shows and the arrows move from. `null` means the
    /// first one listed.
    String? selectedId,
    @Default(false) bool isVoiding,
    @Default(false) bool isSavingBoleta,

    /// A receipt is being queued again: a second press waits, so it does not
    /// print twice.
    @Default(false) bool isReprinting,

    /// A refusal or failure, until the next action.
    String? errorMessage,

    /// What just happened ("Venta N° 12 anulada."), until the next action.
    String? notice,

    /// Set by a BR-77 refusal, until the page reopens the dialog.
    VoidRetry? overdrawRetry,
  }) = SalesListReady;
}

extension SalesListReadyView on SalesListReady {
  /// The sales whose receipt number contains what she typed, newest first.
  List<Sale> get visibleSales {
    final sales = sessionSales?.sales ?? const <Sale>[];
    final digits = query.trim();
    if (digits.isEmpty) return sales;
    return sales.where((s) => '${s.receiptNumber}'.contains(digits)).toList();
  }

  /// The sale the detail shows: the one picked, if still listed, or the
  /// first one.
  Sale? get selected {
    final sales = visibleSales;
    if (sales.isEmpty) return null;
    for (final sale in sales) {
      if (sale.id == selectedId) return sale;
    }
    return sales.first;
  }

  /// Why [sale] cannot be voided by whoever is looking, or `null` when it
  /// can. A voided sale has nothing to void. The page shows this in place of
  /// the button; the transaction checks the same rules again.
  String? whyCannotVoid(Sale sale) {
    if (sale.isVoided) return null;
    if (sellingStatus is SellingEarlierDaySession) {
      return SalesStrings.cannotVoidEarlierDay;
    }
    final viewer = userId;
    if (viewer == null ||
        !sale.isVoidableBy(userId: viewer, mayVoidOthers: mayVoidOthers)) {
      return SalesStrings.cannotVoidOthers;
    }
    if (sale.hasTabPart) return SalesStrings.cannotVoidTab;
    return null;
  }
}
