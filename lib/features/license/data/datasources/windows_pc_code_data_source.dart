import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/license/pc_code.dart';
import 'package:licoreria_system/features/license/constants/license_strings.dart';
import 'package:licoreria_system/features/license/domain/repositories/pc_code_reader.dart';
import 'package:meta/meta.dart';
import 'package:win32/win32.dart';

/// The code of this PC, from the identifier Windows gave it when it was
/// installed — BR-128, ADR-0043.
///
/// **The identifier itself never leaves this class**: not to the screen, not
/// to an error, whose context goes to the log.
class WindowsPcCodeDataSource implements PcCodeReader {
  const WindowsPcCodeDataSource({
    @visibleForTesting this.subKey = r'SOFTWARE\Microsoft\Cryptography',
    @visibleForTesting this.valueName = 'MachineGuid',
  });

  final String subKey;
  final String valueName;

  /// Twice what the identifier takes, in bytes.
  static const int _bufferSize = 160;

  @override
  Future<String> read() async => using((arena) {
    final buffer = arena<Uint8>(_bufferSize);
    final size = arena<Uint32>()..value = _bufferSize;
    final result = RegGetValue(
      HKEY_LOCAL_MACHINE,
      subKey.toPcwstr(allocator: arena),
      valueName.toPcwstr(allocator: arena),
      RRF_RT_REG_SZ,
      null,
      buffer,
      size,
    );
    if (result != ERROR_SUCCESS) throw _failure('$result');
    final identifier = buffer.cast<Utf16>().toDartString();
    // Every PC with an empty one would share a code.
    if (identifier.trim().isEmpty) throw _failure('empty');
    return PcCode.fromMachineGuid(identifier);
  });

  static AppError _failure(String code) => AppError.persistence(
    message: LicenseStrings.codeNotRead,
    code: code,
    context: 'RegGetValue',
  );
}
