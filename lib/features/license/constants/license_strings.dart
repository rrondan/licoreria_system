/// Every user-facing string of the `license` feature — prohibition 7.
abstract final class LicenseStrings {
  // ---------------------------------------------------------------- Failures

  static const String codeNotRead =
      'No se pudo leer el código de esta computadora. Cierra el programa y '
      'vuelve a abrirlo.';

  static const String notRead =
      'No se pudo leer la licencia. Cierra el programa y vuelve a abrirlo. Si '
      'sigue igual, carga la licencia otra vez.';

  static const String notSaved =
      'No se pudo guardar la licencia. Vuelve a intentar.';

  // ---------------------------------------------------------------- Refusals

  static const String empty = 'Pega la licencia.';
  static const String notWhole =
      'Eso no es una licencia completa. Copia todo el mensaje, desde LIC1 '
      'hasta el final.';
  static const String badSignature =
      'Esta licencia no es válida. Pide que te la envíen otra vez.';

  /// `{code}`: the PC it is for.
  static const String anotherPc =
      'Esta licencia es de otra computadora, con código {code}. Envía el '
      'código de esta.';
  static const String olderThanKept =
      'Esta licencia es anterior a la que ya tienes. Se queda la actual.';
}
