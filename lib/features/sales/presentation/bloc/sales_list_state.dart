part of 'sales_list_bloc.dart';

@freezed
sealed class SalesListState with _$SalesListState {
  const factory SalesListState.loading() = SalesListLoading;

  const factory SalesListState.failed(String message) = SalesListFailed;

  const factory SalesListState.ready({
    /// `null` with no session open.
    required SessionSales? sessionSales,

    /// `null` until the session has been read once.
    SellingStatus? sellingStatus,
    @Default('') String query,

    /// The sale the detail shows and the arrows move from. `null` means the
    /// first one listed.
    String? selectedId,
    @Default(false) bool isVoiding,

    /// A refusal or failure, until the next action.
    String? errorMessage,

    /// What just happened ("Venta N° 12 anulada."), until the next action.
    String? notice,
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
}
