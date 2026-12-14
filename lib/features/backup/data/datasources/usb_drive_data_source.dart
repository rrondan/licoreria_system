import 'package:licoreria_system/features/backup/domain/entities/usb_drive.dart';

/// Which USB sticks are connected — behind a contract, as every Windows call is
/// (ADR-0028). The container picks one by platform.
abstract interface class UsbDriveDataSource {
  Future<List<UsbDrive>> connectedDrives();
}
