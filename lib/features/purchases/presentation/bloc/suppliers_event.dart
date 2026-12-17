part of 'suppliers_bloc.dart';

@freezed
sealed class SuppliersEvent with _$SuppliersEvent {
  /// The sub-screen opened: start reading the suppliers.
  const factory SuppliersEvent.started() = SuppliersStarted;

  const factory SuppliersEvent.suppliersUpdated(List<Supplier> suppliers) =
      SuppliersUpdated;

  const factory SuppliersEvent.loadFailed() = SuppliersLoadFailed;

  /// What she typed in the search.
  const factory SuppliersEvent.queryChanged(String query) =
      SuppliersQueryChanged;

  /// The supplier dialog was confirmed (BR-127). [id] is `null` for a new one.
  const factory SuppliersEvent.supplierSubmitted({
    required String? id,
    required String name,
    required String ruc,
    required String phone,
    required String notes,
  }) = SuppliersSupplierSubmitted;
}
