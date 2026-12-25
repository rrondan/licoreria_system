import 'dart:convert';

import 'package:crypto/crypto.dart';

/// The code that tells one PC from another, which a license names — BR-128,
/// ADR-0043: `ABCD-EFGH-JKLM-NPQR`.
abstract final class PcCode {
  /// Off Windows, where nothing is sold: only for development.
  static const String development = 'TEST-TEST-TEST-TEST';

  /// No `0`/`O`, no `1`/`I`: she may have to read it out.
  static const String _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static const int _bitsPerCharacter = 5;
  static const int _characters = 16;
  static const int _groupLength = 4;

  static final RegExp _form = RegExp(
    '^[$_alphabet]{$_groupLength}(?:-[$_alphabet]{$_groupLength}){3}\$',
  );

  static bool isValid(String text) => _form.hasMatch(text);

  /// The code of the PC that Windows calls [machineGuid]: the first 80 bits of
  /// its SHA-256, the most significant ones first. The identifier cannot be
  /// worked out from the code, so the code can travel in a message.
  static String fromMachineGuid(String machineGuid) {
    final digest = sha256
        .convert(
          utf8.encode('licoreria-system:${machineGuid.trim().toLowerCase()}'),
        )
        .bytes;
    final characters = [
      for (var index = 0; index < _characters; index++)
        _alphabet[_bitsAt(digest, index * _bitsPerCharacter)],
    ];
    return [
      for (var start = 0; start < _characters; start += _groupLength)
        characters.sublist(start, start + _groupLength).join(),
    ].join('-');
  }

  /// The [_bitsPerCharacter] bits of [bytes] that start at bit [start].
  static int _bitsAt(List<int> bytes, int start) {
    var value = 0;
    for (var bit = start; bit < start + _bitsPerCharacter; bit++) {
      value = value << 1 | bytes[bit ~/ 8] >> (7 - bit % 8) & 1;
    }
    return value;
  }
}
