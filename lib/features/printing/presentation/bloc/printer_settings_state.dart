part of 'printer_settings_bloc.dart';

@freezed
sealed class PrinterSettingsState with _$PrinterSettingsState {
  const factory PrinterSettingsState.loading() = PrinterSettingsLoading;

  /// Windows' printers could not be listed.
  const factory PrinterSettingsState.failed(String message) =
      PrinterSettingsFailed;

  const factory PrinterSettingsState.ready({
    /// Installed in Windows, by name.
    required List<String> printers,

    /// The one in use, `null` until she picks one. It may be missing from
    /// [printers]: uninstalled since.
    required String? selected,
    @Default(false) bool isPrinting,
    String? errorMessage,

    /// "Prueba enviada a …".
    String? notice,
  }) = PrinterSettingsReady;
}
