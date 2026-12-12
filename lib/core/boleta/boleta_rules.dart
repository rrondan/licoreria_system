import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/constants/boleta_strings.dart';

/// What a Boleta's fields may hold. The dialogs ask field by field
/// (ADR-0039); the datasources ask again for the whole of it, inside their
/// transaction, whatever the caller checked.
abstract final class BoletaRules {
  /// Digits a number is stored with, so "46" and "000046" are the same paper.
  static const int numberWidth = 6;
  static const int maxNumberDigits = 8;
  static const int maxSeriesLength = 4;
  static const int idNumberDigits = 8;

  static final RegExp _series = RegExp('^[A-Z0-9]{1,$maxSeriesLength}\$');
  static final RegExp _idNumber = RegExp('^[0-9]{$idNumberDigits}\$');
  static final RegExp _digits = RegExp('^[0-9]{1,$maxNumberDigits}\$');

  static String? seriesError(String? text) =>
      _series.hasMatch(_seriesOf(text ?? ''))
      ? null
      : BoletaStrings.seriesInvalid;

  static String? numberError(String? text) {
    final digits = (text ?? '').trim();
    return _digits.hasMatch(digits) && int.parse(digits) > 0
        ? null
        : BoletaStrings.numberInvalid;
  }

  /// Blank is fine here: whether it is required depends on the total (BR-42).
  static String? idNumberError(String? text) {
    final digits = (text ?? '').trim();
    return digits.isEmpty || _idNumber.hasMatch(digits)
        ? null
        : BoletaStrings.idNumberInvalid;
  }

  /// What is wrong with [boleta], or `null`.
  static String? error(Boleta boleta) =>
      seriesError(boleta.series) ??
      numberError(boleta.number) ??
      idNumberError(boleta.customerIdNumber);

  /// What she typed as it is stored. Call after validating.
  static Boleta normalized({
    required String series,
    required String number,
    required String? idNumber,
  }) {
    final id = (idNumber ?? '').trim();
    return Boleta(
      series: _seriesOf(series),
      number: formatNumber(int.parse(number.trim())),
      customerIdNumber: id.isEmpty ? null : id,
    );
  }

  static String formatNumber(int number) => '$number'.padLeft(numberWidth, '0');

  static String _seriesOf(String text) => text.trim().toUpperCase();
}
