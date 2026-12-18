import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/administrator_pin.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/auth/pin_format.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/core/utils/search_query.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/entities/handed_returnable.dart';
import 'package:licoreria_system/features/purchases/domain/entities/price_under_cost.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_packaging.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_product.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_document_type.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_line_draft.dart';
import 'package:licoreria_system/features/purchases/domain/entities/recorded_purchase.dart';
import 'package:licoreria_system/features/purchases/domain/entities/supplier.dart';
import 'package:licoreria_system/features/purchases/domain/repositories/purchases_repository.dart';
import 'package:licoreria_system/features/purchases/domain/repositories/suppliers_repository.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/handed_returnable_rules.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/purchase_cost_rules.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/purchase_search.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/record_purchase_usecase.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/save_supplier_usecase.dart';
import 'package:licoreria_system/features/purchases/presentation/forms/purchase_labels.dart';
import 'package:licoreria_system/features/purchases/presentation/forms/purchase_line_input.dart';

part 'purchase_bloc.freezed.dart';
part 'purchase_event.dart';
part 'purchase_state.dart';

/// The Compras tab: a purchase written and recorded — F5, BR-115.
///
/// The administrator writes on her own. The assistant first sees the panel
/// where the administrator types her PIN; only a right one gives the
/// [AdministratorAuthorization] the purchase is written with. It covers that
/// one purchase: discarding it, or "Nueva compra" after recording, asks again.
///
/// Created by its page and closed with it, never a singleton: "Cambiar
/// usuario" leaves the shell, and the purchase and its authorization go with
/// it (BR-115).
///
/// Every purchase starts with "Sin proveedor", and a supplier chosen is never
/// carried to the next (BR-127). Nor are the counts of the empties handed to
/// the supplier (BR-32): each one follows what the lines carry until she
/// types in it, and is forgotten when its row hides. The suppliers follow the table live
/// (ADR-0022); when they cannot be read, the purchase goes on without one.
@injectable
class PurchaseBloc extends Bloc<PurchaseEvent, PurchaseState> {
  PurchaseBloc(
    this._repository,
    this._currentUser,
    this._administratorPin,
    this._recordPurchase,
    this._suppliersRepository,
    this._saveSupplier,
  ) : super(const PurchaseState.loading()) {
    on<PurchaseStarted>(_onStarted);
    on<PurchaseCatalogUpdated>(_onCatalogUpdated);
    on<PurchaseLoadFailed>(_onLoadFailed);
    on<PurchasePinChanged>(_onPinChanged);
    on<PurchaseAuthorizationRequested>(_onAuthorizationRequested);
    on<PurchaseQueryChanged>(_onQueryChanged);
    on<PurchaseResultHighlightMoved>(_onResultHighlightMoved);
    on<PurchaseQuerySubmitted>(_onQuerySubmitted);
    on<PurchaseResultPicked>(_onResultPicked);
    on<PurchaseLinePackagingChosen>(_onLinePackagingChosen);
    on<PurchaseLinePacksChanged>(_onLinePacksChanged);
    on<PurchaseLineCostChanged>(_onLineCostChanged);
    on<PurchaseLineRemoved>(_onLineRemoved);
    on<PurchaseDocumentTypeChanged>(_onDocumentTypeChanged);
    on<PurchaseDocumentNumberChanged>(_onDocumentNumberChanged);
    on<PurchaseSuppliersUpdated>(_onSuppliersUpdated);
    on<PurchaseSuppliersLoadFailed>(_onSuppliersLoadFailed);
    on<PurchaseSupplierChosen>(_onSupplierChosen);
    on<PurchaseSupplierSubmitted>(_onSupplierSubmitted);
    on<PurchaseHandedCountChanged>(_onHandedCountChanged);
    on<PurchaseAllHandedChosen>(_onAllHandedChosen);
    on<PurchaseNoneHandedChosen>(_onNoneHandedChosen);
    on<PurchaseRecordRequested>(_onRecordRequested);
    on<PurchaseDiscarded>(_onDiscarded);
    on<PurchaseNewPurchaseStarted>(_onNewPurchaseStarted);
  }

  final PurchasesRepository _repository;
  final CurrentUser _currentUser;
  final AdministratorPin _administratorPin;
  final RecordPurchaseUseCase _recordPurchase;
  final SuppliersRepository _suppliersRepository;
  final SaveSupplierUseCase _saveSupplier;

  StreamSubscription<List<PurchasableProduct>>? _subscription;
  StreamSubscription<List<Supplier>>? _suppliersSubscription;

  /// The last catalog read, kept while the panel or the summary is shown.
  List<PurchasableProduct>? _catalog;

  /// The last suppliers read, kept like [_catalog] for the next purchase.
  List<Supplier> _suppliers = const [];
  bool _suppliersFailed = false;

  /// The administrator the assistant's panel asks for.
  User? _administrator;

  int _nextKey = 0;
  int _focusSerial = 0;

  bool get _isAdmin => _currentUser.value?.isAdmin ?? false;

  Future<void> _onStarted(
    PurchaseStarted event,
    Emitter<PurchaseState> emit,
  ) async {
    await _subscription?.cancel();
    // A failed read is shown, not swallowed (D6.4's lesson).
    _subscription = _repository.watchPurchasableProducts().listen(
      (catalog) => add(PurchaseEvent.catalogUpdated(catalog)),
      onError: (Object _) => add(const PurchaseEvent.loadFailed()),
    );
    await _suppliersSubscription?.cancel();
    // Shown beside the picker, not in place of the purchase.
    _suppliersSubscription = _suppliersRepository.watchSuppliers().listen(
      (suppliers) => add(PurchaseEvent.suppliersUpdated(suppliers)),
      onError: (Object _) => add(const PurchaseEvent.suppliersLoadFailed()),
    );
    if (_isAdmin) return;
    final result = await _administratorPin.activeAdministrator();
    // The catalog may have failed while she waited: that text stays.
    if (state is! PurchaseLoading) return;
    switch (result) {
      case Success(:final data):
        _administrator = data;
        emit(_panel(data));
      case Error():
        emit(const PurchaseState.failed(PurchasesStrings.loadFailed));
    }
  }

  /// The lines follow the catalog: a product's stock and cost are previewed
  /// from the latest read, and the empties a line carries from its links now.
  /// The packaging she chose is kept as it was. A returnable no longer
  /// carried loses its count (BR-33).
  void _onCatalogUpdated(
    PurchaseCatalogUpdated event,
    Emitter<PurchaseState> emit,
  ) {
    _catalog = event.catalog;
    final current = state;
    if (current is PurchaseWriting) {
      final byId = {for (final product in event.catalog) product.id: product};
      emit(
        current
            .copyWith(
              catalog: event.catalog,
              lines: [
                for (final line in current.lines)
                  line.copyWith(product: byId[line.product.id] ?? line.product),
              ],
            )
            ._handedPruned,
      );
    } else if (current is PurchaseLoading && _isAdmin) {
      emit(_empty(authorization: null));
    }
  }

  /// In place of the purchase, the panel or the summary: nothing is recorded
  /// from here.
  void _onLoadFailed(PurchaseLoadFailed event, Emitter<PurchaseState> emit) =>
      emit(const PurchaseState.failed(PurchasesStrings.loadFailed));

  void _onPinChanged(PurchasePinChanged event, Emitter<PurchaseState> emit) {
    final current = state;
    if (current is! PurchaseAuthorizing || current.checking) return;
    final digits = event.pin.replaceAll(RegExp(r'\D'), '');
    emit(
      current.copyWith(
        pin: digits.length > PinFormat.length
            ? digits.substring(0, PinFormat.length)
            : digits,
        errorMessage: null,
      ),
    );
  }

  /// BR-117: a PIN shorter than 4 digits is never checked, so it never counts
  /// towards the wait.
  Future<void> _onAuthorizationRequested(
    PurchaseAuthorizationRequested event,
    Emitter<PurchaseState> emit,
  ) async {
    final current = state;
    if (current is! PurchaseAuthorizing ||
        current.checking ||
        current.pin.length < PinFormat.length) {
      return;
    }
    emit(current.copyWith(checking: true, errorMessage: null));
    final result = await _administratorPin.authorize(
      administratorId: current.administratorId,
      pin: current.pin,
    );
    final after = state;
    if (after is! PurchaseAuthorizing) return;
    switch (result) {
      case Success(:final data):
        emit(_empty(authorization: data));
      case Error(:final error):
        emit(
          after.copyWith(pin: '', checking: false, errorMessage: error.message),
        );
    }
  }

  void _onQueryChanged(
    PurchaseQueryChanged event,
    Emitter<PurchaseState> emit,
  ) => _update(
    emit,
    (s) => s.copyWith(query: event.query, highlightedResult: 0, message: null),
  );

  void _onResultHighlightMoved(
    PurchaseResultHighlightMoved event,
    Emitter<PurchaseState> emit,
  ) => _update(emit, (s) {
    final count = s.results.length;
    if (count == 0) return s;
    return s.copyWith(
      highlightedResult: (s.highlightedResult + event.delta).clamp(
        0,
        count - 1,
      ),
    );
  });

  /// BR-03: a code is looked up among every packaging; anything else adds
  /// the highlighted name result. What she typed before a scan is part of
  /// what she searched, not a quantity.
  void _onQuerySubmitted(
    PurchaseQuerySubmitted event,
    Emitter<PurchaseState> emit,
  ) => _update(emit, (s) {
    final term = s.query.trim();
    if (term.isEmpty) return s;
    if (SearchQuery.isBarcode(term)) {
      return _apply(s, PurchaseSearch.byBarcode(s.catalog, term), term);
    }
    final results = s.results;
    if (results.isEmpty) return s;
    return _apply(
      s,
      PurchaseSearch.forProduct(results[s.highlightedResult]),
      term,
    );
  });

  void _onResultPicked(
    PurchaseResultPicked event,
    Emitter<PurchaseState> emit,
  ) => _update(emit, (s) {
    final product = s.catalog.where((p) => p.id == event.productId).firstOrNull;
    if (product == null) return s;
    return _apply(s, PurchaseSearch.forProduct(product), s.query);
  });

  void _onLinePackagingChosen(
    PurchaseLinePackagingChosen event,
    Emitter<PurchaseState> emit,
  ) => _updateLine(emit, event.key, (line) {
    final packaging = line.product.purchasePackagings
        .where((p) => p.id == event.packagingId)
        .firstOrNull;
    return packaging == null ? line : line.copyWith(packaging: packaging);
  });

  void _onLinePacksChanged(
    PurchaseLinePacksChanged event,
    Emitter<PurchaseState> emit,
  ) => _updateLine(
    emit,
    event.key,
    (line) => line.copyWith(packsText: event.text),
  );

  void _onLineCostChanged(
    PurchaseLineCostChanged event,
    Emitter<PurchaseState> emit,
  ) => _updateLine(
    emit,
    event.key,
    (line) => line.copyWith(costText: event.text),
  );

  void _onLineRemoved(PurchaseLineRemoved event, Emitter<PurchaseState> emit) =>
      _update(
        emit,
        (s) => s.copyWith(
          lines: [
            for (final line in s.lines)
              if (line.key != event.key) line,
          ],
          message: null,
        ),
      );

  void _onDocumentTypeChanged(
    PurchaseDocumentTypeChanged event,
    Emitter<PurchaseState> emit,
  ) => _update(emit, (s) => s.copyWith(documentType: event.type));

  void _onDocumentNumberChanged(
    PurchaseDocumentNumberChanged event,
    Emitter<PurchaseState> emit,
  ) => _update(emit, (s) => s.copyWith(documentNumber: event.number));

  /// ADR-0022: a supplier chosen and renamed shows its new name; one that
  /// left the list — deleted by a later sync — clears to "Sin proveedor",
  /// unless it was just registered and this list was read before it.
  void _onSuppliersUpdated(
    PurchaseSuppliersUpdated event,
    Emitter<PurchaseState> emit,
  ) {
    _suppliers = event.suppliers;
    _suppliersFailed = false;
    final current = state;
    if (current is! PurchaseWriting) return;
    final chosen = current.supplier;
    final listed = chosen == null
        ? null
        : event.suppliers.where((s) => s.id == chosen.id).firstOrNull;
    final keep = listed == null && current.supplierUnlisted;
    emit(
      current.copyWith(
        suppliers: event.suppliers,
        suppliersFailed: false,
        supplier: keep ? chosen : listed,
        supplierUnlisted: keep,
      ),
    );
  }

  /// The picker offers only "Sin proveedor"; the rest of the purchase stays,
  /// and it records without one.
  void _onSuppliersLoadFailed(
    PurchaseSuppliersLoadFailed event,
    Emitter<PurchaseState> emit,
  ) {
    _suppliers = const [];
    _suppliersFailed = true;
    final current = state;
    if (current is! PurchaseWriting) return;
    emit(
      current.copyWith(
        suppliers: const [],
        suppliersFailed: true,
        supplier: null,
        supplierUnlisted: false,
      ),
    );
  }

  /// BR-127: nothing else on the purchase changes.
  void _onSupplierChosen(
    PurchaseSupplierChosen event,
    Emitter<PurchaseState> emit,
  ) => _update(emit, (s) {
    final id = event.supplierId;
    if (id == s.supplier?.id) return s;
    if (id == null) return s.copyWith(supplier: null, supplierUnlisted: false);
    final chosen = s.suppliers.where((supplier) => supplier.id == id);
    return chosen.isEmpty
        ? s
        : s.copyWith(supplier: chosen.first, supplierUnlisted: false);
  });

  /// BR-127: the administrator registers a supplier from the purchase, and
  /// it is chosen at once, before the list holds it.
  Future<void> _onSupplierSubmitted(
    PurchaseSupplierSubmitted event,
    Emitter<PurchaseState> emit,
  ) async {
    final current = state;
    if (current is! PurchaseWriting ||
        current.recording ||
        current.savingSupplier ||
        !current.mayManageSuppliers) {
      return;
    }
    emit(current.copyWith(savingSupplier: true, supplierError: null));
    final result = await _saveSupplier(
      SaveSupplierParams(
        id: null,
        name: event.name,
        ruc: event.ruc,
        phone: event.phone,
        notes: event.notes,
      ),
    );
    final after = state;
    if (after is! PurchaseWriting) return;
    switch (result) {
      case Success(:final data):
        final listed = after.suppliers.where((s) => s.id == data.id);
        emit(
          after.copyWith(
            savingSupplier: false,
            supplier: listed.isEmpty ? data : listed.first,
            supplierUnlisted: listed.isEmpty,
          ),
        );
      case Error(:final error):
        emit(
          after.copyWith(savingSupplier: false, supplierError: error.message),
        );
    }
  }

  /// BR-33: from now on the row keeps what she typed, '' included, until the
  /// row hides or "Entregué todos". A row not shown takes nothing.
  void _onHandedCountChanged(
    PurchaseHandedCountChanged event,
    Emitter<PurchaseState> emit,
  ) => _update(emit, (s) {
    final id = event.returnableProductId;
    if (!s.handedRows.any((row) => row.productId == id)) return s;
    return s.copyWith(handedTexts: {...s.handedTexts, id: event.text});
  });

  void _onAllHandedChosen(
    PurchaseAllHandedChosen event,
    Emitter<PurchaseState> emit,
  ) => _update(emit, (s) => s.copyWith(handedTexts: const {}));

  void _onNoneHandedChosen(
    PurchaseNoneHandedChosen event,
    Emitter<PurchaseState> emit,
  ) => _update(
    emit,
    (s) => s.copyWith(
      handedTexts: {for (final row in s.handedRows) row.productId: '0'},
    ),
  );

  /// ADR-0039: the first save shows every wrong field, and records nothing
  /// while one is.
  Future<void> _onRecordRequested(
    PurchaseRecordRequested event,
    Emitter<PurchaseState> emit,
  ) async {
    final current = state;
    if (current is! PurchaseWriting || current.recording) return;
    if (current.lines.isEmpty) {
      emit(current.copyWith(message: PurchasesStrings.emptyPurchase));
      return;
    }
    if (current.hasErrors) {
      emit(current.copyWith(showErrors: true, message: null));
      return;
    }
    emit(current.copyWith(showErrors: true, recording: true, message: null));
    final result = await _recordPurchase(
      RecordPurchaseParams(
        lines: current._drafts,
        documentType: current.documentType,
        documentNumber: current.documentNumber,
        authorization: current.authorization,
        supplierId: current.supplier?.id,
        // Every row shown, those at 0 included (BR-32).
        handedReturnables: [
          for (final row in current.handedRows)
            HandedReturnable(
              returnableProductId: row.productId,
              carried: row.carried,
              count: row.count,
            ),
        ],
      ),
    );
    final after = state;
    if (after is! PurchaseWriting) return;
    switch (result) {
      case Success(:final data):
        emit(PurchaseState.recorded(data));
      // The lines stay as she typed them, to correct (BR-06).
      case Error(:final error):
        emit(after.copyWith(recording: false, message: error.message));
    }
  }

  void _onDiscarded(PurchaseDiscarded event, Emitter<PurchaseState> emit) {
    final current = state;
    if (current is! PurchaseWriting || current.recording) return;
    _restart(emit);
  }

  void _onNewPurchaseStarted(
    PurchaseNewPurchaseStarted event,
    Emitter<PurchaseState> emit,
  ) {
    if (state is! PurchaseRecorded) return;
    _restart(emit);
  }

  /// An empty purchase for the administrator; the panel again for the
  /// assistant, since the authorization covered one purchase (BR-115).
  void _restart(Emitter<PurchaseState> emit) {
    final administrator = _administrator;
    if (_isAdmin || administrator == null) {
      emit(_empty(authorization: null));
    } else {
      emit(_panel(administrator));
    }
  }

  /// A product and packaging already on a line, or a
  /// product whose line has no packaging yet, take her to that line instead
  /// of adding a second one.
  PurchaseWriting _apply(
    PurchaseWriting s,
    PurchaseLookup lookup,
    String term,
  ) {
    String refused(String text, Map<String, String> values) =>
        AppStrings.replace(text, values);
    switch (lookup) {
      case PurchaseLookupUnknown():
        return s.copyWith(
          message: refused(PurchasesStrings.barcodeUnknown, {'barcode': term}),
        );
      case PurchaseLookupDuplicate():
        return s.copyWith(
          message: refused(PurchasesStrings.barcodeDuplicated, {
            'barcode': term,
          }),
        );
      case PurchaseLookupInactive(:final product):
        return s.copyWith(
          message: refused(PurchasesStrings.productInactive, {
            'product': product.name,
          }),
        );
      case PurchaseLookupNoPurchasePackaging(:final product):
        return s.copyWith(
          message: refused(PurchasesStrings.noPurchasePackaging, {
            'product': product.name,
          }),
        );
      case PurchaseLookupFound(:final product, :final packaging):
        final existing = s.lines
            .where(
              (line) =>
                  line.product.id == product.id &&
                  line.packaging?.id == packaging?.id,
            )
            .firstOrNull;
        final line =
            existing ??
            PurchaseLineInput(
              key: _nextKey++,
              product: product,
              packaging: packaging,
            );
        return s.copyWith(
          lines: existing == null ? [...s.lines, line] : s.lines,
          query: '',
          highlightedResult: 0,
          message: null,
          focus: _focusOn(line.key, packaging),
        );
    }
  }

  LineFocus _focusOn(int key, PurchasablePackaging? packaging) => LineFocus(
    key: key,
    field: packaging == null ? LineField.packaging : LineField.packs,
    serial: _focusSerial++,
  );

  /// With "Sin proveedor": a supplier is never carried over (BR-127).
  PurchaseState _empty({required AdministratorAuthorization? authorization}) =>
      PurchaseState.writing(
        catalog: _catalog ?? const [],
        authorization: authorization,
        suppliers: _suppliers,
        suppliersFailed: _suppliersFailed,
        mayManageSuppliers: _currentUser.can(Permission.manageSuppliers),
      );

  static PurchaseState _panel(User administrator) => PurchaseState.authorizing(
    administratorId: administrator.id,
    administratorName: administrator.name,
  );

  void _update(
    Emitter<PurchaseState> emit,
    PurchaseWriting Function(PurchaseWriting) change,
  ) {
    final current = state;
    if (current is! PurchaseWriting || current.recording) return;
    emit(change(current)._handedPruned);
  }

  void _updateLine(
    Emitter<PurchaseState> emit,
    int key,
    PurchaseLineInput Function(PurchaseLineInput) change,
  ) => _update(
    emit,
    (s) => s.copyWith(
      lines: [
        for (final line in s.lines) line.key == key ? change(line) : line,
      ],
      message: null,
    ),
  );

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await _suppliersSubscription?.cancel();
    return super.close();
  }
}
