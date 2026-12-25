/// Every user-facing string of the `license` feature — prohibition 7.
abstract final class LicenseStrings {
  // ------------------------------------------------------------------ Screen

  static const String title = 'Licencia';
  static const String help =
      'La licencia permite vender en esta computadora hasta una fecha. Sin '
      'ella, todo lo demás sigue funcionando.';
  static const String loading = 'Cargando…';
  static const String code = 'Código de esta computadora';
  static const String codeHelp =
      'Envía este código a quien instaló el programa. Te responderá con la '
      'licencia.';
  static const String copyCode = 'Copiar código';
  static const String codeCopied = 'Código copiado.';
  static const String field = 'Pega aquí la licencia';
  static const String loadLicense = 'Cargar licencia';

  // ------------------------------------------------------------------ Status
  // `{fecha}`: the last day covered. `{gracia}`: the last day of the grace.
  // `{hoy}`: the date Windows shows.

  static const String none = 'Esta computadora no tiene licencia.';
  static const String active = 'Licencia activa. Vence el {fecha}.';
  static const String expiring =
      'La licencia vence el {fecha}. Si cargas la renovación antes, no '
      'pierdes los días que quedan.';
  static const String grace =
      'La licencia venció el {fecha}. Puedes vender hasta el {gracia}.';
  static const String expired =
      'La licencia venció el {fecha}. La computadora dice que hoy es {hoy}: '
      'si no es la fecha correcta, corrígela en Windows.';
  static const String clockBehind =
      'La computadora dice que hoy es {hoy}, pero el programa ya se usó '
      'después de esa fecha. Corrígela en Windows. Si la fecha está bien, '
      'pide una licencia nueva.';
  static const String notRequired =
      'Esta es la versión de demostración: no necesita licencia.';

  // ---------------------------------------------------------------- Accepted

  static const String loaded = 'Licencia cargada. Vence el {fecha}.';
  static const String loadedExpired =
      'Licencia cargada, pero venció el {fecha}.';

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
