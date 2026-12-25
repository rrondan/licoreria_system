part of 'sale_bloc.dart';

@freezed
sealed class SaleState with _$SaleState {
  const factory SaleState.loading() = SaleLoading;

  const factory SaleState.failed(String message) = SaleFailed;

  const factory SaleState.ready({
    required List<SellablePackaging> catalog,

    /// `null` until the session has been read once.
    SellingStatus? sellingStatus,

    /// `null` until it has been worked out once. **Not a case of
    /// [sellingStatus]**, which also says whether a tab can be paid (BR-128).
    LicenseStatus? license,

    /// `null` until it has been read: checkout then suggests no number.
    BoletaBook? boletaBook,

    /// Who may buy on the tab, with what they owe (BR-80, BR-82).
    @Default(<TabCustomer>[]) List<TabCustomer> tabCustomers,
    @Default(Cart()) Cart cart,

    /// The line the keyboard acts on: the one just added, or the one chosen
    /// with the arrows.
    int? selectedLine,
    @Default('') String query,
    @Default(0) int highlightedResult,
    @Default(false) bool isSaving,

    /// The last sale recorded, how it was paid and the change she gave for
    /// it. Shown while the cart is empty; the next line added clears it.
    RecordedSale? lastSale,
    int? lastChange,
    @Default(<SalePayment>[]) List<SalePayment> lastPayments,

    /// A refusal or failure to show until the next action.
    String? errorMessage,

    /// A code that matched nothing (BR-93), shown under the field until she
    /// types. Enter on the same code, or "Darlo de alta", opens quick add.
    String? unknownBarcode,
    @Default(1) int unknownQuantity,

    /// Set when an unknown code should open quick add; [quickAddToken] moves
    /// so the screen opens it once.
    String? quickAddBarcode,
    @Default(1) int quickAddQuantity,
    @Default(0) int quickAddToken,

    /// A code just created in quick add, added to the cart as soon as the
    /// catalog brings it.
    String? awaitingBarcode,
    @Default(1) int awaitingQuantity,
  }) = SaleReady;
}

extension SaleReadyView on SaleReady {
  /// What the name filter finds (BR-08). Empty while the field holds a code
  /// or nothing.
  List<SellablePackaging> get results {
    final term = SaleQuery.nameTerm(query);
    return term == null ? const [] : PackagingSearch.byName(catalog, term);
  }

  bool get canCheckout =>
      !cart.isEmpty &&
      sellingStatus is SellingOpen &&
      (license?.sells ?? false) &&
      !isSaving &&
      unavailableLines.isEmpty;

  /// Lines whose packaging stopped being sold while in the cart: they block
  /// checkout until removed (PR #10 review, B1).
  Set<int> get unavailableLines => cart.unavailableIn(catalog);

  /// BR-23: line [index] takes more than the stock on hand, counting every
  /// line of the same product. A warning only.
  bool exceedsStock(int index) {
    final packaging = cart.lines[index].packaging;
    final onHand = catalog
        .where((p) => p.productId == packaging.productId)
        .map((p) => p.currentStock)
        .firstOrNull;
    return cart.baseQuantityOf(packaging.productId) >
        (onHand ?? packaging.currentStock);
  }

  /// The stock on hand of line [index]'s product, as the catalog has it now.
  int stockOf(int index) {
    final packaging = cart.lines[index].packaging;
    return catalog
            .where((p) => p.productId == packaging.productId)
            .map((p) => p.currentStock)
            .firstOrNull ??
        packaging.currentStock;
  }
}
