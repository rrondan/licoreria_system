/// Every user-facing string of the `backup` feature — prohibition 7.
abstract final class BackupStrings {
  static const String title = 'Respaldo';

  static const String help =
      'El sistema guarda una copia de tus datos al cerrar la caja y cada día '
      'que se abre. Quedan en esta computadora, las de los últimos 14 días. Si '
      'la computadora se malogra, solo te salva la copia del USB.';

  static const String loading = 'Cargando…';
  static const String loadFailed = 'No se pudo leer la carpeta de respaldos.';

  // ----------------------------------------------------------------- Status

  static const String lastCopy = 'Última copia en esta computadora';
  static const String lastUsbCopy = 'Última copia en USB';
  static const String never = 'Todavía ninguna';

  /// "sábado 12 dic., 22:40".
  static const String dayAndTime = '{day}, {time}';

  /// Under the last USB copy, once a week has gone by (BR-125).
  static const String usbDueHelp =
      'Hace más de una semana que no se copia. Conecta tu memoria USB.';

  static const String usbHelp =
      'Después de la primera copia, el sistema reconoce esa memoria: si está '
      'conectada, también guarda ahí cada copia automática.';

  /// The copy is not encrypted (BR-126).
  static const String privacy =
      'La memoria lleva tus ventas y los datos de tus clientes. Guárdala en '
      'un lugar seguro.';

  // ---------------------------------------------------------------- Actions

  static const String copyNow = 'Copiar ahora';
  static const String copyToUsb = 'Copiar a USB';
  static const String openFolder = 'Abrir carpeta';
  static const String copyHere = 'Copiar aquí';
  static const String copying = 'Copiando…';
  static const String copyingToUsb = 'Copiando al USB. No lo retires.';

  static const String chooseDrive = 'Hay más de una memoria. ¿En cuál?';

  /// "VENTAS (E:)", as Windows names it.
  static const String driveWithLabel = '{label} ({root})';
  static const String driveWithoutLabel = 'Memoria USB ({root})';

  static const String copied = 'Copia guardada.';
  static const String copiedToUsb =
      'Copia guardada en {drive}. Ya puedes retirarla.';

  // ---------------------------------------------------------------- Failures

  static const String copyFailed =
      'No se pudo guardar la copia. Vuelve a intentar; si continúa, avisa al '
      'técnico.';
  static const String copyDamaged =
      'La copia salió dañada y se descartó. Vuelve a intentar; si continúa, '
      'avisa al técnico.';
  static const String noUsb =
      'No se encontró ninguna memoria USB. Conéctala, espera unos segundos y '
      'vuelve a intentar.';
  static const String usbCopyFailed =
      'No se pudo copiar al USB. Revisa que siga conectado y vuelve a '
      'intentar.';
  static const String usbFull =
      'No queda espacio en el USB. Libera espacio y vuelve a intentar.';
  static const String usbNotRead = 'No se pudieron buscar las memorias USB.';
  static const String folderNotOpened = 'No se pudo abrir la carpeta.';
  static const String settingsNotRead =
      'No se pudo leer cuándo fue la última copia a USB.';
  static const String settingsNotSaved =
      'La copia se guardó en el USB, pero no se pudo anotar la fecha.';

  // ------------------------------------------------------------ The dark bar

  static const String barFailed = 'No se pudo respaldar';
  static const String barUsbFailed = 'Falló la copia al USB';
  static const String barUsbDue = 'Falta copiar al USB';
}
