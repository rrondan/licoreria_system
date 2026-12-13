/// Every user-facing string of the `store` feature — prohibition 7.
abstract final class StoreStrings {
  static const String title = 'Datos de la tienda';

  /// The first step of the first-run setup.
  static const String setupSubtitle =
      'Es la primera vez que se abre el sistema. Empecemos por los datos que '
      'salen en cada ticket. Después podrás corregirlos.';

  /// The administrator signed in and the store's data was never captured.
  static const String missingSubtitle =
      'Faltan los datos de la tienda. Salen en cada ticket.';

  static const String settingsHelp =
      'Salen en los tickets que se impriman desde ahora. Solo se guardan en '
      'esta computadora.';

  static const String loading = 'Cargando…';
  static const String loadFailed =
      'No se pudieron leer los datos de la tienda.';

  // ----------------------------------------------------------------- Fields

  static const String tradeNameLabel = 'Nombre comercial';
  static const String tradeNameHint = 'Como la conocen tus clientes';
  static const String rucLabel = 'RUC';
  static const String rucHint = '11 dígitos';
  static const String addressLabel = 'Dirección';
  static const String phoneLabel = 'Teléfono (opcional)';
  static const String categoryLabel = 'Categoría NRUS';

  /// One per category. `{limit}` is its monthly threshold (BR-50).
  static const String categoryOption =
      'Categoría {category} · hasta {limit} al mes';

  static const String cutoffLabel = 'El día de ventas empieza a las';
  static const String cutoffHelp =
      'Lo que vendas antes de esa hora cuenta para el día anterior.';
  static const String cutoffLocked =
      'Ya no se puede cambiar: pasaría ventas registradas a otro día.';

  /// Every hour offered is in the morning (BR-11).
  static const String cutoffOption = '{hour}:00 a. m.';

  static const String footerLabel = 'Mensaje al final del ticket (opcional)';
  static const String footerHint = 'Gracias por su compra';

  // ---------------------------------------------------------------- Actions

  static const String next = 'Continuar';
  static const String save = 'Guardar';
  static const String saving = 'Guardando…';
  static const String saved = 'Datos guardados.';

  // ------------------------------------------------------------- Validation

  static const String tradeNameRequired = 'Escribe el nombre de la tienda.';
  static const String addressRequired = 'Escribe la dirección.';
  static const String rucLength = 'El RUC tiene 11 dígitos.';
  static const String rucInvalid = 'Ese RUC no es válido. Revisa cada número.';
  static const String categoryRequired = 'Elige la categoría.';
  static const String cutoffInvalid = 'Elige una hora de la lista.';
}
