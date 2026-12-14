part of 'backup_bloc.dart';

/// What is being copied, while it is.
enum BackupTask { toFolder, toUsb }

@freezed
sealed class BackupState with _$BackupState {
  const factory BackupState.loading() = BackupLoading;

  const factory BackupState.failed(String message) = BackupFailed;

  const factory BackupState.ready({
    required BackupStatus status,

    /// The last time, the status could not be read: [status] is the one before.
    @Default(false) bool isStale,
    BackupTask? running,

    /// The sticks to choose from, when there is more than one; else empty.
    @Default(<UsbDrive>[]) List<UsbDrive> drives,
    String? errorMessage,

    /// "Copia guardada."
    String? notice,
  }) = BackupReady;
}
