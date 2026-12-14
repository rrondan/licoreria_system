part of 'backup_bloc.dart';

@freezed
sealed class BackupEvent with _$BackupEvent {
  const factory BackupEvent.opened() = BackupOpened;

  /// The copies changed, or a copy failed.
  const factory BackupEvent.statusUpdated(BackupStatus status) =
      BackupStatusUpdated;

  const factory BackupEvent.statusFailed() = BackupStatusFailed;

  /// "Copiar ahora".
  const factory BackupEvent.copyRequested() = BackupCopyRequested;

  /// "Copiar a USB".
  const factory BackupEvent.usbCopyRequested() = BackupUsbCopyRequested;

  /// "Copiar aquí", with more than one stick connected.
  const factory BackupEvent.driveChosen(UsbDrive drive) = BackupDriveChosen;

  /// "Abrir carpeta".
  const factory BackupEvent.folderRequested() = BackupFolderRequested;

  /// She left the screen: what it said was about then.
  const factory BackupEvent.messageDismissed() = BackupMessageDismissed;
}
