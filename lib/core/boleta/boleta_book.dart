import 'package:freezed_annotation/freezed_annotation.dart';

part 'boleta_book.freezed.dart';

/// What recording a Boleta needs to know before she types: the two regulatory
/// thresholds, read from `parameters` and never written in code, and the next
/// number of the book she is on.
@freezed
sealed class BoletaBook with _$BoletaBook {
  const factory BoletaBook({
    /// `document_threshold`: a sale over it calls for a Boleta of its own
    /// (BR-43). Céntimos.
    required int documentThreshold,

    /// `id_number_threshold`: a Boleta over it needs the DNI (BR-42).
    required int idNumberThreshold,

    /// The series of the last Boleta recorded, and the number after its
    /// highest. A suggestion she can type over; `null` before the first one.
    required String? nextSeries,
    required String? nextNumber,
  }) = _BoletaBook;

  const BoletaBook._();

  /// [merchandise] is what was sold, the deposits left out (BR-103, decided
  /// 2026-12-11).
  bool callsForBoleta(int merchandise) => merchandise > documentThreshold;

  bool requiresIdNumber(int total) => total > idNumberThreshold;
}
