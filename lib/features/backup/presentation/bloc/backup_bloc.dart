import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/backup/constants/backup_strings.dart';
import 'package:licoreria_system/features/backup/domain/entities/backup_status.dart';
import 'package:licoreria_system/features/backup/domain/entities/usb_drive.dart';
import 'package:licoreria_system/features/backup/domain/repositories/backup_repository.dart';
import 'package:licoreria_system/features/backup/domain/usecases/copy_to_usb_usecase.dart';
import 'package:licoreria_system/features/backup/domain/usecases/make_backup_usecase.dart';
import 'package:licoreria_system/features/backup/presentation/usb_drive_label.dart';

part 'backup_bloc.freezed.dart';
part 'backup_event.dart';
part 'backup_state.dart';

/// The Respaldo screen (BR-123, BR-124) and its place on the dark bar
/// (BR-125), each with an instance of its own.
@injectable
class BackupBloc extends Bloc<BackupEvent, BackupState> {
  BackupBloc(this._backups, this._makeBackup, this._copyToUsb)
    : super(const BackupState.loading()) {
    on<BackupOpened>(_onOpened);
    on<BackupStatusUpdated>(_onStatusUpdated);
    on<BackupStatusFailed>(_onStatusFailed);
    on<BackupCopyRequested>(_onCopyRequested);
    on<BackupUsbCopyRequested>(_onUsbCopyRequested);
    on<BackupDriveChosen>(_onDriveChosen);
    on<BackupFolderRequested>(_onFolderRequested);
    on<BackupMessageDismissed>(_onMessageDismissed);
  }

  final BackupRepository _backups;
  final MakeBackupUseCase _makeBackup;
  final CopyToUsbUseCase _copyToUsb;

  StreamSubscription<BackupStatus>? _status;

  Future<void> _onOpened(BackupOpened event, Emitter<BackupState> emit) async {
    await _status?.cancel();
    _status = _backups.watchStatus().listen(
      (status) => add(BackupEvent.statusUpdated(status)),
      onError: (Object _) => add(const BackupEvent.statusFailed()),
    );
  }

  void _onStatusUpdated(BackupStatusUpdated event, Emitter<BackupState> emit) {
    final current = state;
    emit(
      current is BackupReady
          ? current.copyWith(status: event.status)
          : BackupState.ready(status: event.status),
    );
  }

  void _onStatusFailed(BackupStatusFailed event, Emitter<BackupState> emit) {
    final current = state;
    emit(
      current is BackupReady
          ? current.copyWith(errorMessage: BackupStrings.loadFailed)
          : const BackupState.failed(BackupStrings.loadFailed),
    );
  }

  Future<void> _onCopyRequested(
    BackupCopyRequested event,
    Emitter<BackupState> emit,
  ) async {
    if (!_start(emit, BackupTask.toFolder)) return;
    _finish(
      emit,
      await _makeBackup(const NoParams()),
      notice: BackupStrings.copied,
    );
  }

  Future<void> _onUsbCopyRequested(
    BackupUsbCopyRequested event,
    Emitter<BackupState> emit,
  ) async {
    if (!_start(emit, BackupTask.toUsb)) return;
    switch (await _backups.connectedUsbDrives()) {
      case Error(:final error):
        _stop(emit, errorMessage: error.message);
      case Success(data: []):
        _stop(emit, errorMessage: BackupStrings.noUsb);
      case Success(data: [final only]):
        await _copyTo(only, emit);
      case Success(data: final drives):
        _stop(emit, drives: drives);
    }
  }

  Future<void> _onDriveChosen(
    BackupDriveChosen event,
    Emitter<BackupState> emit,
  ) async {
    if (!_start(emit, BackupTask.toUsb)) return;
    await _copyTo(event.drive, emit);
  }

  Future<void> _copyTo(UsbDrive drive, Emitter<BackupState> emit) async =>
      _finish(
        emit,
        await _copyToUsb(drive),
        notice: AppStrings.replace(BackupStrings.copiedToUsb, {
          'drive': drive.displayName,
        }),
      );

  Future<void> _onFolderRequested(
    BackupFolderRequested event,
    Emitter<BackupState> emit,
  ) async {
    final result = await _backups.openFolder();
    final current = state;
    if (current is! BackupReady) return;
    if (result case Error(:final error)) {
      emit(current.copyWith(errorMessage: error.message, notice: null));
    }
  }

  void _onMessageDismissed(
    BackupMessageDismissed event,
    Emitter<BackupState> emit,
  ) {
    final current = state;
    if (current is! BackupReady) return;
    emit(
      current.copyWith(
        errorMessage: null,
        notice: null,
        drives: const <UsbDrive>[],
      ),
    );
  }

  /// Says that [task] runs. `false` when one already does, or there is nothing
  /// on the screen yet.
  bool _start(Emitter<BackupState> emit, BackupTask task) {
    final current = state;
    if (current is! BackupReady || current.running != null) return false;
    emit(
      current.copyWith(
        running: task,
        drives: const <UsbDrive>[],
        errorMessage: null,
        notice: null,
      ),
    );
    return true;
  }

  void _finish(
    Emitter<BackupState> emit,
    Result<void, AppError> result, {
    required String notice,
  }) => switch (result) {
    Success() => _stop(emit, notice: notice),
    Error(:final error) => _stop(emit, errorMessage: error.message),
  };

  /// The state is read again: the status may have changed meanwhile.
  void _stop(
    Emitter<BackupState> emit, {
    List<UsbDrive> drives = const <UsbDrive>[],
    String? errorMessage,
    String? notice,
  }) {
    final current = state;
    if (current is! BackupReady) return;
    emit(
      current.copyWith(
        running: null,
        drives: drives,
        errorMessage: errorMessage,
        notice: notice,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _status?.cancel();
    return super.close();
  }
}
