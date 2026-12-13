part of 'store_bloc.dart';

@freezed
sealed class StoreEvent with _$StoreEvent {
  const factory StoreEvent.started() = StoreStarted;

  const factory StoreEvent.settingsUpdated(StoreSettings settings) =
      StoreSettingsUpdated;

  const factory StoreEvent.loadFailed() = StoreLoadFailed;

  const factory StoreEvent.submitted(Store store) = StoreSubmitted;

  /// She typed something else, or left the screen: what was said about the last
  /// save no longer holds.
  const factory StoreEvent.messageDismissed() = StoreMessageDismissed;
}
