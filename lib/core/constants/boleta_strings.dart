/// The user-facing texts about the Boleta, shared by the sale, the Ventas tab
/// and the close — prohibition 7.
abstract final class BoletaStrings {
  static const String series = 'Serie';
  static const String seriesHint = '001';
  static const String number = 'Número';
  static const String numberHint = '000123';
  static const String idNumber = 'DNI del cliente';
  static const String idNumberOptional = 'DNI del cliente (opcional)';

  /// The next paper of the book, already filled in. `{boleta}`.
  static const String next = 'Boleta {boleta}';
  static const String nextHelp =
      'Es la que sigue. Revisa que el talonario tenga ese número.';
  static const String typedHelp =
      'Copia la serie y el número que vienen impresos en el talonario.';
  static const String change = 'Cambiar número';

  /// Where the DNI can be added too.
  static const String changeWithId = 'Cambiar número o DNI';

  // ------------------------------------------------------------- Validation
  static const String seriesInvalid = 'De 1 a 4 letras o números.';
  static const String numberInvalid = 'Escribe el número de la boleta.';
  static const String idNumberInvalid = 'El DNI tiene 8 números.';

  /// BR-42, INV-14. `{amount}`.
  static const String idNumberRequired =
      'Para una boleta de más de {amount} hace falta el DNI.';

  /// `{boleta}`, `{number}`.
  static const String usedBySale =
      'La boleta {boleta} ya está anotada en la venta N° {number}.';

  /// `{boleta}`.
  static const String usedByClose =
      'La boleta {boleta} ya está anotada en un cierre de caja.';
}
