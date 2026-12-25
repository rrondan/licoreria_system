import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/license/license_status.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/license/domain/repositories/license_repository.dart';
import 'package:licoreria_system/features/license/domain/usecases/load_license_usecase.dart';
import 'package:licoreria_system/features/license/presentation/license_labels.dart';

part 'license_bloc.freezed.dart';
part 'license_event.dart';
part 'license_state.dart';

/// The Licencia screen — BR-128.
@injectable
class LicenseBloc extends Bloc<LicenseEvent, LicenseState> {
  LicenseBloc(this._licenses, this._loadLicense)
    : super(const LicenseState.loading()) {
    on<LicenseOpened>(_onOpened);
    on<LicenseStatusUpdated>(_onStatusUpdated);
    on<LicenseCodeCopied>(_onCodeCopied);
    on<LicenseTextChanged>(_onTextChanged);
    on<LicenseLoadRequested>(_onLoadRequested);
    on<LicenseMessageDismissed>(_onMessageDismissed);
  }

  final LicenseRepository _licenses;
  final LoadLicenseUseCase _loadLicense;

  StreamSubscription<LicenseStatus>? _status;
  String? _pcCode;

  Future<void> _onOpened(
    LicenseOpened event,
    Emitter<LicenseState> emit,
  ) async {
    switch (await _licenses.readPcCode()) {
      case Error():
        emit(const LicenseState.codeUnreadable());
      case Success(:final data):
        _pcCode = data;
        await _status?.cancel();
        // Closed while the code was being read: nobody would cancel it.
        if (isClosed) return;
        _status = _licenses.watchStatus().listen(
          (status) => add(LicenseEvent.statusUpdated(status)),
        );
    }
  }

  void _onStatusUpdated(
    LicenseStatusUpdated event,
    Emitter<LicenseState> emit,
  ) {
    final current = state;
    final pcCode = _pcCode;
    if (current is LicenseReady) {
      emit(current.copyWith(status: event.status));
    } else if (pcCode != null) {
      emit(LicenseState.ready(status: event.status, pcCode: pcCode));
    }
  }

  void _onCodeCopied(LicenseCodeCopied event, Emitter<LicenseState> emit) {
    final current = state;
    if (current is LicenseReady) emit(current.copyWith(isCodeCopied: true));
  }

  void _onTextChanged(LicenseTextChanged event, Emitter<LicenseState> emit) {
    final current = state;
    if (current is LicenseReady) emit(current.copyWith(refusal: null));
  }

  /// One load at a time, and none until there is a code to check it with.
  Future<void> _onLoadRequested(
    LicenseLoadRequested event,
    Emitter<LicenseState> emit,
  ) async {
    final before = state;
    if (before is! LicenseReady || before.isLoading) return;
    emit(_silent(before).copyWith(isLoading: true));

    final result = await _loadLicense(event.text);
    // Read again: the status changes with the license.
    final current = state;
    if (current is! LicenseReady) return;
    emit(switch (result) {
      Success(:final data) => current.copyWith(
        isLoading: false,
        notice: data.label,
      ),
      Error(:final error) => current.copyWith(
        isLoading: false,
        refusal: error.message,
      ),
    });
  }

  void _onMessageDismissed(
    LicenseMessageDismissed event,
    Emitter<LicenseState> emit,
  ) {
    final current = state;
    if (current is LicenseReady) emit(_silent(current));
  }

  static LicenseReady _silent(LicenseReady state) =>
      state.copyWith(isCodeCopied: false, refusal: null, notice: null);

  @override
  Future<void> close() async {
    await _status?.cancel();
    return super.close();
  }
}
