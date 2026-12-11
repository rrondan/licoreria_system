import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/repositories/base_repository.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/printing/data/datasources/printer_data_source.dart';
import 'package:licoreria_system/features/printing/data/datasources/printer_settings_data_source.dart';
import 'package:licoreria_system/features/printing/data/renderers/esc_pos_receipt_renderer.dart';
import 'package:licoreria_system/features/printing/domain/repositories/printer_repository.dart';

@LazySingleton(as: PrinterRepository)
class PrinterRepositoryImpl extends BaseRepository
    implements PrinterRepository {
  const PrinterRepositoryImpl(
    this._printer,
    this._settings,
    this._renderer,
    this._clock,
  );

  final PrinterDataSource _printer;
  final PrinterSettingsDataSource _settings;
  final EscPosReceiptRenderer _renderer;
  final Clock _clock;

  @override
  Future<Result<List<String>, AppError>> installedPrinters() =>
      guard(_printer.installedPrinters);

  @override
  Future<Result<String?, AppError>> selectedPrinter() =>
      guard(_settings.selectedPrinter);

  @override
  Future<Result<void, AppError>> selectPrinter(String name) =>
      guard(() => _settings.selectPrinter(name));

  @override
  Future<Result<void, AppError>> send(List<int> bytes) => guard(
    () async => _printer.send(await _settings.requireSelectedPrinter(), bytes),
  );

  @override
  Future<Result<void, AppError>> printTestPage() =>
      send(_renderer.renderTestPage(at: _clock.now()));
}
