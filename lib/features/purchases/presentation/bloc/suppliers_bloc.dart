import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/core/utils/search_text.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/entities/supplier.dart';
import 'package:licoreria_system/features/purchases/domain/repositories/suppliers_repository.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/save_supplier_usecase.dart';

part 'suppliers_bloc.freezed.dart';
part 'suppliers_event.dart';
part 'suppliers_state.dart';

/// "Proveedores", the sub-screen of Compras — BR-127: every supplier, a search
/// over the name, and registering or editing one.
///
/// The list comes from a stream (ADR-0022): a supplier saved here, or from the
/// purchase, shows with no reload. The route is the administrator's alone
/// (BR-113), and the use case checks the role again.
@injectable
class SuppliersBloc extends Bloc<SuppliersEvent, SuppliersState> {
  SuppliersBloc(this._repository, this._saveSupplier)
    : super(const SuppliersState.loading()) {
    on<SuppliersStarted>(_onStarted);
    on<SuppliersUpdated>(_onSuppliersUpdated);
    on<SuppliersLoadFailed>(_onLoadFailed);
    on<SuppliersQueryChanged>(_onQueryChanged);
    on<SuppliersSupplierSubmitted>(_onSupplierSubmitted);
  }

  final SuppliersRepository _repository;
  final SaveSupplierUseCase _saveSupplier;

  StreamSubscription<List<Supplier>>? _suppliers;

  Future<void> _onStarted(
    SuppliersStarted event,
    Emitter<SuppliersState> emit,
  ) async {
    await _suppliers?.cancel();
    // A failed read is shown, not swallowed (D6.4's lesson).
    _suppliers = _repository.watchSuppliers().listen(
      (suppliers) => add(SuppliersEvent.suppliersUpdated(suppliers)),
      onError: (Object _) => add(const SuppliersEvent.loadFailed()),
    );
  }

  void _onSuppliersUpdated(
    SuppliersUpdated event,
    Emitter<SuppliersState> emit,
  ) {
    final current = state;
    emit(
      current is SuppliersReady
          ? current.copyWith(suppliers: event.suppliers)
          : SuppliersState.ready(suppliers: event.suppliers),
    );
  }

  void _onLoadFailed(SuppliersLoadFailed event, Emitter<SuppliersState> emit) =>
      emit(const SuppliersState.failed(PurchasesStrings.suppliersLoadFailed));

  void _onQueryChanged(
    SuppliersQueryChanged event,
    Emitter<SuppliersState> emit,
  ) {
    final current = state;
    if (current is SuppliersReady) emit(current.copyWith(query: event.query));
  }

  /// Saves one at a time. The dialog that sent it reads the refusal.
  Future<void> _onSupplierSubmitted(
    SuppliersSupplierSubmitted event,
    Emitter<SuppliersState> emit,
  ) async {
    final before = state;
    if (before is! SuppliersReady || before.isSaving) return;
    emit(before.copyWith(isSaving: true, errorMessage: null));
    final result = await _saveSupplier(
      SaveSupplierParams(
        id: event.id,
        name: event.name,
        ruc: event.ruc,
        phone: event.phone,
        notes: event.notes,
      ),
    );
    final after = state;
    if (after is! SuppliersReady) return;
    emit(switch (result) {
      // The one saved is listed: a search would hide it.
      Success() => after.copyWith(isSaving: false, query: ''),
      Error(:final error) => after.copyWith(
        isSaving: false,
        errorMessage: error.message,
      ),
    });
  }

  @override
  Future<void> close() async {
    await _suppliers?.cancel();
    return super.close();
  }
}
