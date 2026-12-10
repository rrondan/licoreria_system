/// Every user-facing string of the `users` feature — prohibition 7.
///
/// Spanish, because the shopkeeper reads it (CLAUDE.md, Language). The role
/// labels and "Cambiar usuario" live in `AppStrings`, because the catalog and the
/// router show them too.
abstract final class UsersStrings {
  // ----------------------------------------------------------------- Sign-in

  static const String signInTitle = '¿Quién atiende?';
  static const String signInSubtitle = 'Elige tu nombre e ingresa tu PIN.';
  static const String enterPinFor = 'PIN de {name}';
  static const String wrongPin = 'PIN incorrecto. Vuelve a intentar.';
  static const String chooseAnotherUser = 'Elegir otro usuario';
  static const String forgotPin = 'Olvidé mi PIN';
  static const String deletePinDigit = 'Borrar';
  static const String checkingPin = 'Verificando…';
  static const String loading = 'Cargando…';

  // ------------------------------------------------------------ First admin

  static const String createAdminTitle = 'Crear administrador';
  static const String createAdminSubtitle =
      'Es la primera vez que se abre el sistema. Crea el usuario de la dueña: '
      'podrá hacer todo, incluido agregar a quien la ayude en el mostrador.';
  static const String nameLabel = 'Nombre';
  static const String nameHint = 'Como quieres que aparezca en pantalla';
  static const String pinLabel = 'PIN de 4 dígitos';
  static const String pinConfirmationLabel = 'Repite el PIN';
  static const String createAdmin = 'Crear administrador';
  static const String saving = 'Guardando…';

  // ---------------------------------------------------------- Recovery code

  static const String recoveryCodeTitle = 'Tu código de recuperación';
  static const String recoveryCodeExplanation =
      'Anótalo en papel y guárdalo en un lugar seguro. Si olvidas tu PIN, con '
      'este código podrás crear uno nuevo. No se volverá a mostrar.';
  static const String recoveryCodeAcknowledged = 'Ya lo anoté';

  static const String recoverTitle = 'Recuperar PIN de administrador';
  static const String recoverSubtitle =
      'Escribe el código de recuperación que anotaste y elige un PIN nuevo. '
      'Después te daremos un código nuevo: el anterior deja de servir.';
  static const String recoveryCodeLabel = 'Código de recuperación';
  static const String recoveryCodeHint = 'XXXX-XXXX-XXXX';
  static const String newPinLabel = 'PIN nuevo de 4 dígitos';
  static const String recover = 'Crear PIN nuevo';
  static const String backToSignIn = 'Volver';

  // ------------------------------------------------------------ Management

  static const String usersTitle = 'Usuarios';
  static const String addAssistant = 'Agregar asistente';
  static const String addAssistantTitle = 'Nuevo asistente';
  static const String addAssistantHelp =
      'Puede vender, anular ventas de la caja abierta, registrar retiros e '
      'ingresos, y abrir y cerrar la caja. No puede editar productos ni '
      'precios, ni ver reportes.';
  static const String changePin = 'Cambiar PIN';
  static const String changePinTitle = 'Cambiar PIN de {name}';
  static const String currentPinLabel = 'PIN actual';
  static const String currentPinHelp =
      'Por seguridad, cambiar el PIN de un administrador pide el PIN que tiene '
      'ahora. Si lo olvidó, usa "Olvidé mi PIN" al ingresar.';
  static const String deactivate = 'Desactivar';
  static const String reactivate = 'Reactivar';
  static const String inactive = 'Inactivo';
  static const String you = '(tú)';
  static const String save = 'Guardar';
  static const String pinChanged = 'PIN cambiado.';
  static const String assistantAdded = 'Asistente agregado.';

  // ------------------------------------------------------------ Validation

  static const String validationNameRequired = 'Escribe un nombre.';
  static const String validationPinFormat =
      'El PIN debe tener exactamente 4 dígitos.';
  static const String validationPinMismatch = 'Los dos PIN no coinciden.';
  static const String validationRecoveryCodeFormat =
      'El código tiene 12 letras y números, como XXXX-XXXX-XXXX.';

  // ---------------------------------------------------------------- Business

  static const String wrongRecoveryCode =
      'Ese código de recuperación no es válido.';
  static const String usersAlreadyExist =
      'Ya hay usuarios registrados. Ingresa con tu PIN.';
  static const String lastActiveAdmin =
      'Debe quedar al menos un administrador activo.';
  static const String cannotDeactivateYourself =
      'No puedes desactivar tu propio usuario mientras lo usas.';
  static const String userInactive =
      'Este usuario está desactivado. Pide al administrador que lo reactive.';

  /// BR-117. `{wait}` is [waitSeconds] or [waitMinutes].
  static const String pinLocked =
      'Demasiados intentos con PIN incorrecto. Espera {wait} y vuelve a '
      'intentar.';
  static const String waitSeconds = '{seconds} s';
  static const String waitMinutes = '{minutes} min';

  /// BR-118.
  static const String currentPinRequired =
      'Para cambiar el PIN de un administrador, escribe primero su PIN actual.';
}
