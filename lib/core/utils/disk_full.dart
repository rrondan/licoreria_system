import 'dart:io';

/// Tells a full disk apart from any other failure to write a file: it is the
/// one she can fix herself.
extension DiskFull on FileSystemException {
  /// `ERROR_HANDLE_DISK_FULL` and `ERROR_DISK_FULL` on Windows, `ENOSPC` on
  /// macOS.
  static const Set<int> _codes = {39, 112, 28};

  bool get isDiskFull => _codes.contains(osError?.errorCode);
}
