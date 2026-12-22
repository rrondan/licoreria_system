import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/utils/disk_full.dart';

void main() {
  bool isFull(OSError? error) => FileSystemException('', '', error).isDiskFull;

  test('should know a full disk by its code, on Windows and on macOS', () {
    for (final code in [39, 112, 28]) {
      expect(isFull(OSError('', code)), isTrue, reason: '$code');
    }
  });

  test('should not take another failure for a full disk', () {
    for (final code in [5, 32]) {
      expect(isFull(OSError('', code)), isFalse, reason: '$code');
    }
    expect(isFull(null), isFalse);
  });
}
