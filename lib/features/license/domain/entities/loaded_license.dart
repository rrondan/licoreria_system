import 'package:freezed_annotation/freezed_annotation.dart';

part 'loaded_license.freezed.dart';

/// What to say of a license just kept — BR-128.
@freezed
sealed class LoadedLicense with _$LoadedLicense {
  const factory LoadedLicense({
    required DateTime until,

    /// Its last day is already past. It is kept all the same: the status says
    /// what it allows.
    required bool hasEnded,
  }) = _LoadedLicense;
}
