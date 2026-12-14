import 'package:freezed_annotation/freezed_annotation.dart';

part 'usb_drive.freezed.dart';

/// A USB stick connected to the PC.
@freezed
sealed class UsbDrive with _$UsbDrive {
  const factory UsbDrive({
    /// Where it is: `E:\` on Windows. It changes with the port, so a stick is
    /// never remembered by it.
    required String root,

    /// The name she gave it, `null` when it has none.
    required String? label,

    /// Whether it already holds copies of this app. That is how a stick is
    /// recognised, and what lets the automatic copies go to it (BR-124).
    required bool hasBackups,
  }) = _UsbDrive;
}
