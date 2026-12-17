part of 'suppliers_bloc.dart';

@freezed
sealed class SuppliersState with _$SuppliersState {
  const factory SuppliersState.loading() = SuppliersLoading;

  const factory SuppliersState.failed(String message) = SuppliersFailed;

  const factory SuppliersState.ready({
    /// Every supplier not deleted, in the repository's order.
    required List<Supplier> suppliers,
    @Default('') String query,
    @Default(false) bool isSaving,

    /// Why the last save was refused, until the next one.
    String? errorMessage,
  }) = SuppliersReady;
}

extension SuppliersReadyView on SuppliersReady {
  /// The suppliers whose name holds what she typed, ignoring case and accents.
  List<Supplier> get visible =>
      suppliers.where((s) => SearchText.matches(s.name, query)).toList();
}
