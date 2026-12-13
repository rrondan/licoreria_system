part of 'store_bloc.dart';

@freezed
sealed class StoreState with _$StoreState {
  const factory StoreState.loading() = StoreLoading;

  const factory StoreState.failed(String message) = StoreFailed;

  const factory StoreState.ready({
    required StoreSettings settings,
    @Default(false) bool isSaving,

    /// The last press of the button saved, until the next action.
    @Default(false) bool isSaved,
    String? errorMessage,
  }) = StoreReady;
}
