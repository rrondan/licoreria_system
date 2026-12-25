import 'package:freezed_annotation/freezed_annotation.dart';

part 'license.freezed.dart';

/// What lets one PC sell until a date — BR-128. The developer issues it, and
/// the app checks who signed it with no internet (ADR-0043).
///
/// Pure Dart, as all of this folder: `tool/license.dart` issues with the same
/// code that the app reads with, and runs with no Flutter.
@freezed
sealed class License with _$License {
  const factory License({
    /// The PC it is for (`PcCode`).
    required String pc,

    /// To the second, in UTC. The one issued last is the one that counts.
    required DateTime issuedAt,

    /// The last business day it covers (BR-10): a local date with no time.
    required DateTime until,
  }) = _License;
}
