import 'package:freezed_annotation/freezed_annotation.dart';

part 'boleta.freezed.dart';

/// A physical Boleta from the book, as she records it — BR-41. The system
/// never issues one: it keeps the series and number of the paper she filled
/// in, for one sale or for the day's undocumented sales (BR-43).
///
/// In `core/` because the sales and the cash features both record one, and a
/// feature does not import another (CLAUDE.md, Architecture).
@freezed
sealed class Boleta with _$Boleta {
  const factory Boleta({
    required String series,
    required String number,

    /// The customer's DNI: required over S/ 700 (BR-42, INV-14), or when the
    /// customer asks for it. Never on the day's consolidated Boleta.
    required String? customerIdNumber,
  }) = _Boleta;

  const Boleta._();

  /// "001-000046", as it reads on the paper.
  String get label => '$series-$number';
}
