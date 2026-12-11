part of 'printer_settings_bloc.dart';

@freezed
sealed class PrinterSettingsEvent with _$PrinterSettingsEvent {
  /// The screen opened, or "Actualizar".
  const factory PrinterSettingsEvent.opened() = PrinterSettingsOpened;

  /// "Usar esta".
  const factory PrinterSettingsEvent.printerSelected(String name) =
      PrinterSettingsPrinterSelected;

  /// "Imprimir prueba".
  const factory PrinterSettingsEvent.testPrintRequested() =
      PrinterSettingsTestPrintRequested;
}
