part of 'purchase_bloc.dart';

/// One row of "Envases entregados al proveedor" as the screen shows it
/// (BR-32): the returnable, what the lines carried ("Llegaron"), the text of
/// its "Entregados" and the count it reads as, its refusal — shown from the
/// first "Registrar compra" on (ADR-0039) — and its warning (BR-23), shown as
/// she types.
typedef HandedReturnableRow = ({
  String productId,
  String name,
  int carried,
  String text,
  int count,
  String? error,
  String? warning,
});

/// The field of a line the keyboard goes to.
enum LineField { packaging, packs }

/// Where the focus goes after a line is added or found again — BR-03.
@freezed
sealed class LineFocus with _$LineFocus {
  const factory LineFocus({
    required int key,
    required LineField field,

    /// Moves on every request, so the same line asked twice is focused
    /// twice.
    required int serial,
  }) = _LineFocus;
}

@freezed
sealed class PurchaseState with _$PurchaseState {
  const factory PurchaseState.loading() = PurchaseLoading;

  const factory PurchaseState.failed(String message) = PurchaseFailed;

  /// The assistant's panel: the administrator types her PIN (BR-115). No cost
  /// is shown here (BR-110).
  const factory PurchaseState.authorizing({
    required String administratorId,
    required String administratorName,
    @Default('') String pin,
    @Default(false) bool checking,
    String? errorMessage,
  }) = PurchaseAuthorizing;

  /// The purchase being written — F5 steps 1 to 3.
  const factory PurchaseState.writing({
    required List<PurchasableProduct> catalog,

    /// The administrator's, when an assistant writes it; null for her.
    required AdministratorAuthorization? authorization,
    @Default(<PurchaseLineInput>[]) List<PurchaseLineInput> lines,
    @Default(PurchaseDocumentType.none) PurchaseDocumentType documentType,
    @Default('') String documentNumber,
    @Default('') String query,
    @Default(0) int highlightedResult,

    /// Set on the first "Registrar compra": from then on each field shows
    /// what is wrong as she types (ADR-0039).
    @Default(false) bool showErrors,
    @Default(false) bool recording,

    /// What the search found wrong, or why the purchase was refused.
    String? message,
    LineFocus? focus,

    /// Every supplier not deleted, alphabetically, as the picker lists them.
    @Default(<Supplier>[]) List<Supplier> suppliers,

    /// The supplier chosen; null is "Sin proveedor", how every purchase
    /// starts (BR-127).
    Supplier? supplier,

    /// The one just registered on the purchase, chosen before the list holds
    /// it: kept until a list holding it arrives, so a list read before the
    /// save does not clear it.
    @Default(false) bool supplierUnlisted,

    /// The suppliers could not be read: the picker offers only "Sin
    /// proveedor", and the purchase still records.
    @Default(false) bool suppliersFailed,

    /// Whether whoever writes it may register a supplier (BR-127).
    @Default(false) bool mayManageSuppliers,
    @Default(false) bool savingSupplier,

    /// Why the supplier of the "Nuevo proveedor" dialog was refused.
    String? supplierError,

    /// What she typed in each "Entregados", by returnable product id (BR-33).
    /// A row with no entry follows "Llegaron"; '' was typed, and counts as 0.
    /// An entry goes when its row does, so a row shown again starts over.
    @Default(<String, String>{}) Map<String, String> handedTexts,
  }) = PurchaseWriting;

  /// What was written — F5 step 5.
  const factory PurchaseState.recorded(RecordedPurchase purchase) =
      PurchaseRecorded;
}

extension PurchaseWritingView on PurchaseWriting {
  /// What the name filter finds (BR-08). Empty while the field holds a code
  /// or nothing.
  List<PurchasableProduct> get results {
    final term = SearchQuery.nameTerm(query);
    return term == null ? const [] : PurchaseSearch.byName(catalog, term);
  }

  /// The sum of the subtotals typed so far (F5 step 3).
  int get total => lines.fold(0, (sum, line) => sum + (line.subtotal ?? 0));

  /// The cost per unit the product would have after this purchase, from its
  /// valid lines only; null with none (BR-61).
  int? costAfter(String productId) {
    final product = _productOf(productId);
    return product == null
        ? null
        : PurchaseCostRules.costAfter(product, _drafts);
  }

  /// BR-66: its packagings priced under [costAfter]; none without it.
  List<PriceUnderCost> warningsOf(String productId) {
    final product = _productOf(productId);
    return product == null
        ? const []
        : PurchaseCostRules.warningsFor(product, _drafts);
  }

  /// What to show under [line]'s fields: nothing until the first save.
  PurchaseLineErrors errorsOf(PurchaseLineInput line) => showErrors
      ? line.errors
      : (packaging: null, packs: null, cost: null, subtotal: null);

  String? get totalError =>
      showErrors && _totalTooLarge ? PurchasesStrings.totalTooLarge : null;

  /// Whether a line, the total, or a count of empties holds something the use
  /// case refuses.
  bool get hasErrors =>
      lines.any((line) => line.hasErrors) ||
      _totalTooLarge ||
      handedRows.any((row) => row.count > row.carried);

  bool get _totalTooLarge => total > Money.maxCentimos;

  /// One row per returnable the lines carry, in the order of BR-31; none when
  /// they carry nothing.
  List<HandedReturnableRow> get handedRows => [
    for (final row in HandedReturnableRules.carried(_drafts, catalog))
      _handedRow(row.productId, row.name, row.carried),
  ];

  HandedReturnableRow _handedRow(String productId, String name, int carried) {
    final text = handedTexts[productId] ?? '$carried';
    final count = int.tryParse(text) ?? 0;
    final stock = HandedReturnableRules.stockFor(productId, _drafts, catalog);
    return (
      productId: productId,
      name: name,
      carried: carried,
      text: text,
      count: count,
      error: showErrors && count > carried
          ? PurchaseLabels.handedOverCarried(carried)
          : null,
      warning: HandedReturnableRules.overStock(count: count, stock: stock)
          ? PurchaseLabels.handedOverStock(stock: stock, count: count)
          : null,
    );
  }

  /// Without the counts of rows no longer shown (BR-33): one shown again
  /// starts over, following "Llegaron".
  PurchaseWriting get _handedPruned {
    if (handedTexts.isEmpty) return this;
    final shown = {for (final row in handedRows) row.productId};
    final kept = {
      for (final MapEntry(:key, :value) in handedTexts.entries)
        if (shown.contains(key)) key: value,
    };
    return kept.length == handedTexts.length
        ? this
        : copyWith(handedTexts: kept);
  }

  List<PurchaseLineDraft> get _drafts => [for (final line in lines) line.draft];

  PurchasableProduct? _productOf(String productId) => lines
      .map((line) => line.product)
      .where((product) => product.id == productId)
      .firstOrNull;
}
