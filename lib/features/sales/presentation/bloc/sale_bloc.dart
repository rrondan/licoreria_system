import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/boleta/boleta_book.dart';
import 'package:licoreria_system/core/cash/selling_status.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/license/license_status.dart';
import 'package:licoreria_system/core/license/licensing.dart';
import 'package:licoreria_system/core/tab/tab_customer.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart_line.dart';
import 'package:licoreria_system/features/sales/domain/entities/recorded_sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/entities/sellable_packaging.dart';
import 'package:licoreria_system/features/sales/domain/repositories/sales_repository.dart';
import 'package:licoreria_system/features/sales/domain/usecases/packaging_search.dart';
import 'package:licoreria_system/features/sales/domain/usecases/record_sale_usecase.dart';
import 'package:licoreria_system/features/sales/presentation/bloc/selling_status_watch.dart';
import 'package:licoreria_system/features/sales/presentation/forms/sale_query.dart';

part 'sale_bloc.freezed.dart';
part 'sale_event.dart';
part 'sale_state.dart';

/// The counter: the cart under construction and checkout — F1 to F3.
///
/// The catalog and the session come in as streams (ADR-0022); the cart lives
/// here only, and is not persisted until checkout (glossary, "Cart"). After a
/// sale the cart empties for the next customer, with no dialog in between
/// (F1, steps 8 and 10).
@injectable
class SaleBloc extends Bloc<SaleEvent, SaleState>
    with SellingStatusWatch<SaleEvent, SaleState> {
  SaleBloc(this._repository, this._recordSale, this._licensing)
    : super(const SaleState.loading()) {
    on<SaleStarted>(_onStarted);
    on<SaleCatalogUpdated>(_onCatalogUpdated);
    on<SaleSellingStatusUpdated>(_onSellingStatusUpdated);
    on<SaleLicenseUpdated>(_onLicenseUpdated);
    on<SaleBoletaBookUpdated>(_onBoletaBookUpdated);
    on<SaleTabCustomersUpdated>(_onTabCustomersUpdated);
    on<SaleLoadFailed>(_onLoadFailed);
    on<SaleQueryChanged>(_onQueryChanged);
    on<SaleResultHighlightMoved>(_onResultHighlightMoved);
    on<SaleBarcodeEntered>(_onBarcodeEntered);
    on<SalePackagingPicked>(_onPackagingPicked);
    on<SaleLineSelected>(_onLineSelected);
    on<SaleLineSelectionMoved>(_onLineSelectionMoved);
    on<SaleLineQuantityChanged>(_onLineQuantityChanged);
    on<SaleLineChilledToggled>(_onLineChilledToggled);
    on<SaleLineExchangeChanged>(_onLineExchangeChanged);
    on<SaleLineRemoved>(_onLineRemoved);
    on<SaleQuickAddRequested>(_onQuickAddRequested);
    on<SaleQuickAddReturned>(_onQuickAddReturned);
    on<SaleCheckoutConfirmed>(_onCheckoutConfirmed);
    on<SaleTypedQuantityRefused>(_onTypedQuantityRefused);
    on<SaleMessageDismissed>(_onMessageDismissed);
  }

  final SalesRepository _repository;
  final RecordSaleUseCase _recordSale;
  final Licensing _licensing;

  StreamSubscription<List<SellablePackaging>>? _catalog;
  StreamSubscription<List<TabCustomer>>? _customers;
  StreamSubscription<LicenseStatus>? _licenseStatus;

  /// The last ones read, kept while there is no state to hold them yet.
  BoletaBook? _book;
  LicenseStatus? _license;
  List<TabCustomer> _tabCustomers = const [];

  @override
  SaleEvent boletaBookUpdated(BoletaBook book) =>
      SaleEvent.boletaBookUpdated(book);

  @override
  SalesRepository get statusSource => _repository;

  @override
  SaleEvent statusUpdated(SellingStatus status) =>
      SaleEvent.sellingStatusUpdated(status);

  @override
  SaleEvent statusFailed() => const SaleEvent.loadFailed();

  Future<void> _onStarted(SaleStarted event, Emitter<SaleState> emit) async {
    await _catalog?.cancel();
    // A failed read is shown, not swallowed (D6.4's lesson).
    _catalog = _repository.watchSellablePackagings().listen(
      (catalog) => add(SaleEvent.catalogUpdated(catalog)),
      onError: (Object _) => add(const SaleEvent.loadFailed()),
    );
    await _customers?.cancel();
    _customers = _repository.watchTabCustomers().listen(
      (customers) => add(SaleEvent.tabCustomersUpdated(customers)),
      onError: (Object _) => add(const SaleEvent.loadFailed()),
    );
    await _licenseStatus?.cancel();
    // It has no failure to show: one that cannot be read is a status.
    _licenseStatus = _licensing.watchStatus().listen(
      (license) => add(SaleEvent.licenseUpdated(license)),
    );
    watchSellingStatus();
    watchBoletaBook();
  }

  void _onTabCustomersUpdated(
    SaleTabCustomersUpdated event,
    Emitter<SaleState> emit,
  ) {
    _tabCustomers = event.customers;
    _update(emit, (s) => s.copyWith(tabCustomers: event.customers));
  }

  void _onLicenseUpdated(SaleLicenseUpdated event, Emitter<SaleState> emit) {
    _license = event.license;
    _update(emit, (s) => s.copyWith(license: event.license));
  }

  void _onBoletaBookUpdated(
    SaleBoletaBookUpdated event,
    Emitter<SaleState> emit,
  ) {
    _book = event.book;
    _update(emit, (s) => s.copyWith(boletaBook: event.book));
  }

  /// The cart follows the catalog: a price changed in the Catálogo tab shows
  /// in the cart at once, and is what checkout charges (PR #10 review, B1).
  void _onCatalogUpdated(SaleCatalogUpdated event, Emitter<SaleState> emit) {
    final current = state;
    final ready = current is SaleReady
        ? current.copyWith(
            catalog: event.catalog,
            cart: current.cart.refreshedFrom(event.catalog),
          )
        : SaleState.ready(
            catalog: event.catalog,
            license: _license,
            boletaBook: _book,
            tabCustomers: _tabCustomers,
          ) as SaleReady;
    emit(_resolveAwaiting(ready, last: true));
  }

  void _onSellingStatusUpdated(
    SaleSellingStatusUpdated event,
    Emitter<SaleState> emit,
  ) {
    final current = state;
    if (current is SaleReady) {
      emit(current.copyWith(sellingStatus: event.status));
    } else {
      // The catalog has not arrived yet: hold the status until it does.
      emit(
        SaleState.ready(
          catalog: const [],
          sellingStatus: event.status,
          license: _license,
          boletaBook: _book,
          tabCustomers: _tabCustomers,
        ),
      );
    }
  }

  void _onLoadFailed(SaleLoadFailed event, Emitter<SaleState> emit) {
    final current = state;
    emit(
      current is SaleReady
          ? current.copyWith(errorMessage: SalesStrings.loadFailed)
          : const SaleState.failed(SalesStrings.loadFailed),
    );
  }

  void _onQueryChanged(SaleQueryChanged event, Emitter<SaleState> emit) {
    _update(
      emit,
      (s) => s.copyWith(
        query: event.query,
        highlightedResult: 0,
        // Typing over the unknown code puts the notice away.
        unknownBarcode: event.query.trim() == s.unknownBarcode
            ? s.unknownBarcode
            : null,
      ),
    );
  }

  void _onResultHighlightMoved(
    SaleResultHighlightMoved event,
    Emitter<SaleState> emit,
  ) {
    _update(emit, (s) {
      final count = s.results.length;
      if (count == 0) return s;
      return s.copyWith(
        highlightedResult: (s.highlightedResult + event.delta).clamp(
          0,
          count - 1,
        ),
      );
    });
  }

  void _onBarcodeEntered(SaleBarcodeEntered event, Emitter<SaleState> emit) {
    _update(emit, (s) {
      final matches = PackagingSearch.byBarcode(s.catalog, event.barcode);
      return switch (matches) {
        // BR-93: an unknown code is said under the field first; Enter on the
        // same code again opens quick add with it filled in. A misread scan
        // costs one look, not a form (2026-12-10 redesign).
        [] when s.unknownBarcode == event.barcode => _openQuickAdd(
          s,
          event.barcode,
          event.quantity,
        ),
        [] => s.copyWith(
          query: '',
          errorMessage: null,
          unknownBarcode: event.barcode,
          unknownQuantity: event.quantity,
        ),
        [final packaging] => _add(s, packaging, event.quantity),
        // BR-04: a data error, reported, never resolved by picking one.
        _ => s.copyWith(
          query: '',
          errorMessage: AppStrings.replace(SalesStrings.barcodeDuplicated, {
            'barcode': event.barcode,
          }),
        ),
      };
    });
  }

  void _onPackagingPicked(SalePackagingPicked event, Emitter<SaleState> emit) {
    _update(emit, (s) {
      final packaging = s.catalog
          .where((p) => p.packagingId == event.packagingId)
          .firstOrNull;
      if (packaging == null) return s;
      return _add(s, packaging, event.quantity);
    });
  }

  void _onLineSelected(SaleLineSelected event, Emitter<SaleState> emit) {
    _update(emit, (s) => s.copyWith(selectedLine: event.index));
  }

  void _onLineSelectionMoved(
    SaleLineSelectionMoved event,
    Emitter<SaleState> emit,
  ) {
    _update(emit, (s) {
      final count = s.cart.lines.length;
      if (count == 0) return s;
      final from = s.selectedLine ?? (event.delta > 0 ? -1 : count);
      return s.copyWith(selectedLine: (from + event.delta).clamp(0, count - 1));
    });
  }

  void _onLineQuantityChanged(
    SaleLineQuantityChanged event,
    Emitter<SaleState> emit,
  ) {
    if (event.quantity < 1 || event.quantity > CartLine.maxQuantity) return;
    _updateLine(
      emit,
      event.index,
      (cart) => cart.setQuantity(event.index, event.quantity),
    );
  }

  void _onLineChilledToggled(
    SaleLineChilledToggled event,
    Emitter<SaleState> emit,
  ) {
    _updateLine(emit, event.index, (cart) => cart.toggleChilled(event.index));
  }

  void _onLineExchangeChanged(
    SaleLineExchangeChanged event,
    Emitter<SaleState> emit,
  ) {
    _updateLine(
      emit,
      event.index,
      (cart) => cart.setExchanged(event.index, event.exchanged),
    );
  }

  void _onLineRemoved(SaleLineRemoved event, Emitter<SaleState> emit) {
    _update(emit, (s) {
      if (event.index < 0 || event.index >= s.cart.lines.length) return s;
      final cart = s.cart.remove(event.index);
      return s.copyWith(
        cart: cart,
        selectedLine: cart.isEmpty
            ? null
            : (event.index - 1).clamp(0, cart.lines.length - 1),
      );
    });
  }

  void _onQuickAddRequested(
    SaleQuickAddRequested event,
    Emitter<SaleState> emit,
  ) {
    _update(emit, (s) {
      final barcode = s.unknownBarcode;
      if (barcode == null) return s;
      return _openQuickAdd(s, barcode, s.unknownQuantity);
    });
  }

  SaleReady _openQuickAdd(SaleReady s, String barcode, int quantity) =>
      s.copyWith(
        query: '',
        errorMessage: null,
        unknownBarcode: null,
        unknownQuantity: 1,
        quickAddBarcode: barcode,
        quickAddQuantity: quantity,
        quickAddToken: s.quickAddToken + 1,
      );

  void _onQuickAddReturned(
    SaleQuickAddReturned event,
    Emitter<SaleState> emit,
  ) {
    _update(emit, (s) {
      final cleared = s.copyWith(quickAddBarcode: null);
      if (!event.saved) return cleared;
      // The new product may already be in the catalog, or arrive with the
      // next emission; either way it goes into the cart once (F1, unknown
      // product: "on save, the product goes into the cart").
      return _resolveAwaiting(
        cleared.copyWith(
          awaitingBarcode: event.barcode,
          awaitingQuantity: event.quantity,
        ),
      );
    });
  }

  Future<void> _onCheckoutConfirmed(
    SaleCheckoutConfirmed event,
    Emitter<SaleState> emit,
  ) async {
    final before = state;
    if (before is! SaleReady || before.isSaving) return;
    emit(before.copyWith(isSaving: true, errorMessage: null));

    final result = await _recordSale(
      RecordSaleParams(
        cart: before.cart,
        payments: event.payments,
        change: event.change,
        boleta: event.boleta,
        customerId: event.customerId,
      ),
    );
    // Re-read after the await: the streams may have emitted meanwhile.
    final after = state;
    if (after is! SaleReady) return;
    switch (result) {
      case Success(:final data):
        // Only what was sold leaves the cart: a scan while it was saving
        // stays (PR #10 review, suggestion 1).
        final left = after.cart.without(before.cart);
        emit(
          after.copyWith(
            isSaving: false,
            // Any message here would read as a refusal of a recorded sale.
            errorMessage: null,
            cart: left,
            selectedLine: left.isEmpty ? null : left.lines.length - 1,
            lastSale: data,
            lastChange: event.change,
            lastPayments: event.payments,
          ),
        );
      case Error(:final error):
        // The cart stays as it was: nothing was recorded (BR-21).
        emit(after.copyWith(isSaving: false, errorMessage: error.message));
        // The session closed, or the cutoff hour passed with the screen open:
        // read it again, so Cobrar turns off and says why.
        rewatchSellingStatusAfter(error);
    }
  }

  void _onTypedQuantityRefused(
    SaleTypedQuantityRefused event,
    Emitter<SaleState> emit,
  ) {
    _update(
      emit,
      (s) => s.copyWith(
        errorMessage: AppStrings.replace(SalesStrings.typedQuantityInvalid, {
          'max': Money.formatQuantity(CartLine.maxQuantity),
        }),
      ),
    );
  }

  void _onMessageDismissed(
    SaleMessageDismissed event,
    Emitter<SaleState> emit,
  ) {
    _update(emit, (s) => s.copyWith(errorMessage: null));
  }

  SaleReady _add(SaleReady s, SellablePackaging packaging, int quantity) {
    final (cart, index) = s.cart.add(packaging, quantity);
    return s.copyWith(
      cart: cart,
      selectedLine: index,
      query: '',
      highlightedResult: 0,
      errorMessage: null,
      unknownBarcode: null,
      // The last sale's card stays until the next scan.
      lastSale: null,
      lastChange: null,
      lastPayments: const [],
    );
  }

  /// Adds the product quick add just created, once the catalog has it.
  ///
  /// It waits for one catalog emission at most ([last]): the product and its
  /// packaging are written in one transaction, so the first emission after
  /// the save carries both. A code still missing then, or matching more than
  /// one packaging (BR-04), is dropped rather than kept waiting, so it cannot
  /// fall into a later customer's cart (PR #10 review, suggestion 8).
  SaleReady _resolveAwaiting(SaleReady s, {bool last = false}) {
    final barcode = s.awaitingBarcode;
    if (barcode == null) return s;
    final matches = PackagingSearch.byBarcode(s.catalog, barcode);
    if (matches.length != 1) {
      return last ? s.copyWith(awaitingBarcode: null) : s;
    }
    return _add(
      s.copyWith(awaitingBarcode: null),
      matches.single,
      s.awaitingQuantity,
    );
  }

  void _update(Emitter<SaleState> emit, SaleReady Function(SaleReady) change) {
    final current = state;
    if (current is! SaleReady) return;
    emit(change(current));
  }

  void _updateLine(
    Emitter<SaleState> emit,
    int index,
    Cart Function(Cart) change,
  ) {
    _update(emit, (s) {
      if (index < 0 || index >= s.cart.lines.length) return s;
      return s.copyWith(cart: change(s.cart), selectedLine: index);
    });
  }

  @override
  Future<void> close() async {
    await _catalog?.cancel();
    await _customers?.cancel();
    await _licenseStatus?.cancel();
    return super.close();
  }
}
