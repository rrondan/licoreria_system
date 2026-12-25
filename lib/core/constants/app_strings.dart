/// Shared user-facing text — ADR-0012, rule 1.
///
/// English identifiers, Spanish values. This class is the boundary between the two
/// languages the project speaks: the code is in English (`CLAUDE.md`), the single
/// user is not. There is no i18n and there will not be one.
///
/// Rule 4 of ADR-0012 puts error messages here rather than in the datasource that
/// constructs them, which is where the reference project leaked 16 literals. Every
/// message below is written to say **what to do**, not what failed: the person
/// reading it is behind a counter with customers waiting, and "SqliteException 787"
/// is not an instruction.
library;

abstract final class AppStrings {
  // ---------------------------------------------------------------- Common actions

  static const String cancel = 'Cancelar';
  static const String retry = 'Reintentar';
  static const String search = 'Buscar';

  /// A dialog sent something the screen did not take: nothing was saved, so
  /// she can try again with what she typed still there (audit of PR #16, S1).
  static const String notAnswered =
      'No se pudo completar. No se guardó nada; inténtalo de nuevo.';

  /// Between the facts on one line of a row: a reason and who, a product and
  /// its packaging, a role and "inactiva". One separator for the whole app
  /// (PR #6 review, S7; the catalog and users rows joined with D9).
  static const String detailSeparator = ' · ';

  /// Under a field near its length limit (BR-119): "55/60".
  static const String characterCount = '{current}/{max}';

  // ------------------------------------------------------------------- Users
  //
  // Shared by every feature that hides something from the assistant (BR-113):
  // the router's guard and the use cases that check the role.

  static const String needsAdministrator =
      'Esta acción necesita al administrador. Pídele que ingrese con su PIN.';

  static const String needsAdministratorTitle = 'Necesita al administrador';

  static const String backToStart = 'Volver al inicio';

  static const String switchUser = 'Cambiar usuario';

  static const String manageUsers = 'Usuarios';
  static const String printerSettings = 'Impresora';
  static const String storeData = 'Datos de la tienda';
  static const String backup = 'Respaldo';
  static const String license = 'Licencia';
  static const String reports = 'Reportes';

  static const String roleAdmin = 'Administrador';

  static const String roleAssistant = 'Asistente';

  // --------------------------------------------------------------- PIN check
  //
  // The PIN check lives in core/auth, because sign-in and the purchase's
  // authorization (BR-115) both run it, so its texts live here too.

  static const String wrongPin = 'PIN incorrecto. Vuelve a intentar.';

  static const String userInactive =
      'Este usuario está desactivado. Pide al administrador que lo reactive.';

  /// BR-117. `{wait}` is [waitSeconds] or [waitMinutes].
  static const String pinLocked =
      'Demasiados intentos con PIN incorrecto. Espera {wait} y vuelve a '
      'intentar.';
  static const String waitSeconds = '{seconds} s';
  static const String waitMinutes = '{minutes} min';

  // --------------------------------------------------------------------- RUC
  //
  // The RUC check lives in core/ruc, because the store and its suppliers
  // (BR-127) both take one, so its texts live here too (BR-122).

  static const String rucLength = 'El RUC tiene 11 dígitos.';
  static const String rucInvalid = 'Ese RUC no es válido. Revisa cada número.';

  // ------------------------------------------------------------------- Shell
  //
  // The dark bar every signed-in screen sits under (ADR-0013, 2026-12-10).

  /// The first-run setup (F10): the store, the administrator, the code.
  static const String setupStep = 'Paso {step} de 3';
  static const String back = 'Atrás';

  static const String brand = 'LICORERÍA';
  static const String tabSale = 'Venta';
  static const String tabCatalog = 'Catálogo';
  static const String tabCash = 'Caja';
  static const String tabSales = 'Ventas';
  static const String tabCustomers = 'Clientes';
  static const String tabPurchases = 'Compras';

  // ------------------------------------------------------------------- Dates

  /// "miércoles 9 dic.": `{weekday}`, `{day}`, `{month}`.
  static const String dayFormat = '{weekday} {day} {month}';

  /// "9 dic.": `{day}`, `{month}`.
  static const String shortDayFormat = '{day} {month}';

  /// "sábado 12 dic., 22:40": `{day}`, `{time}`.
  static const String dayAndTime = '{day}, {time}';

  /// Monday first, as `DateTime.weekday` counts (1 to 7).
  static const List<String> weekdays = [
    'lunes',
    'martes',
    'miércoles',
    'jueves',
    'viernes',
    'sábado',
    'domingo',
  ];

  /// Monday first, as [weekdays].
  static const List<String> weekdaysShort = [
    'lun',
    'mar',
    'mié',
    'jue',
    'vie',
    'sáb',
    'dom',
  ];

  /// January first; "setiembre" is how Peru writes septiembre.
  static const List<String> months = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'setiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];

  /// January first; "set." is how Peru shortens septiembre.
  static const List<String> monthsShort = [
    'ene.',
    'feb.',
    'mar.',
    'abr.',
    'may.',
    'jun.',
    'jul.',
    'ago.',
    'set.',
    'oct.',
    'nov.',
    'dic.',
  ];

  // ------------------------------------------------------------------- Units

  /// The sol's symbol. Here rather than inline in a formatter because it is text
  /// the shopkeeper reads, on screen and on the receipt.
  static const String currencySymbol = 'S/';

  /// The locale used for **separators only** — never for translation (ADR-0012,
  /// rule 6).
  ///
  /// Deliberately `es_419` (Latin American Spanish) and **not** `es_PE`, which is
  /// the tag anyone would reach for first. CLDR's `es_PE` data formats
  /// `S/ 8,000.00` as `8.000,00 S/ ` — comma as the decimal separator and the
  /// symbol trailing. The receipt template in `docs/hardware/escpos-printer.md`
  /// writes `S/  87.00`, and that template is what the customer reads at the
  /// counter, so it is the authority. `es_419` produces the separators it uses.
  ///
  /// Symbol placement is not taken from the locale at all — see `Money`.
  static const String numberLocale = 'es_419';

  // ------------------------------------------------------- Persistence failures
  //
  // Consumed by BaseLocalDataSource when it maps a SqliteException (ADR-0009,
  // rule 1). One message per category the operator can tell apart; categories she
  // cannot act on differently share one.

  static const String persistenceDuplicate =
      'Ese dato ya está registrado. Revisa si el producto o el código de barras '
      'ya existe.';

  static const String persistenceMissingReference =
      'Falta un dato relacionado y no se pudo guardar. Vuelve a intentar; si '
      'continúa, avisa al técnico.';

  static const String persistenceRuleViolated =
      'Los datos no cumplen una regla del sistema y no se guardaron. Revisa lo '
      'que ingresaste.';

  static const String persistenceDiskFull =
      'No queda espacio en el disco. Libera espacio y vuelve a intentar.';

  static const String persistenceBusy =
      'La base de datos está ocupada. Espera unos segundos y vuelve a intentar.';

  static const String persistenceCorrupted =
      'La base de datos está dañada. Deja de usar el sistema y avisa al técnico: '
      'hay copias de respaldo en la carpeta backups.';

  static const String persistenceUnexpected =
      'No se pudo guardar la información. Vuelve a intentar; si continúa, avisa '
      'al técnico.';

  // ----------------------------------------------------------------- Folders

  /// Explorer did not open the folder of the copies or of the reports.
  static const String folderNotOpened = 'No se pudo abrir la carpeta.';

  // ----------------------------------------------------------------- Startup
  //
  // The only thing on the screen when the app cannot start.

  static const String olderThanDataTitle =
      'Esta versión de Licorería es más antigua que tus datos';

  static const String olderThanData =
      'No se cambió nada. Instala la versión más nueva para continuar.';

  static const String startupFailureTitle = 'Licorería no pudo abrir';

  static const String startupFailure =
      'Cierra esta ventana y vuelve a abrirla. Si sigue igual, avisa al '
      r'técnico, y no borres nada de la carpeta Documentos\LicoreriaSystem: '
      'ahí están tus datos y las copias de seguridad.';

  static const String unknownFailure =
      'Ocurrió un error inesperado. Avisa al técnico.';

  /// Ends [sentence] with a period, unless it already ends with one: "Caja del
  /// 9 dic." must not read "9 dic..". Spanish lets an abbreviation's period
  /// close the sentence.
  static String endSentence(String sentence) =>
      sentence.endsWith('.') ? sentence : '$sentence.';

  /// Replaces `{key}` placeholders — ADR-0012, rule 5.
  ///
  /// Concatenating a message from fragments puts word order in the caller's hands,
  /// and Spanish does not share English's. A template keeps the whole sentence in
  /// one place, which is the point of this class.
  static String replace(String text, Map<String, String> values) {
    var result = text;
    for (final entry in values.entries) {
      result = result.replaceAll('{${entry.key}}', entry.value);
    }
    return result;
  }
}
