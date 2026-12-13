import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/store/constants/store_strings.dart';
import 'package:licoreria_system/features/store/domain/entities/store.dart';
import 'package:licoreria_system/features/store/domain/entities/store_settings.dart';
import 'package:licoreria_system/features/store/domain/repositories/store_repository.dart';
import 'package:licoreria_system/features/store/domain/usecases/save_store_usecase.dart';

part 'store_bloc.freezed.dart';
part 'store_event.dart';
part 'store_state.dart';

/// "Datos de la tienda", in the first-run setup and in the user menu — BR-121.
@injectable
class StoreBloc extends Bloc<StoreEvent, StoreState> {
  StoreBloc(this._repository, this._saveStore)
    : super(const StoreState.loading()) {
    on<StoreStarted>(_onStarted);
    on<StoreSettingsUpdated>(_onSettingsUpdated);
    on<StoreLoadFailed>(_onLoadFailed);
    on<StoreSubmitted>(_onSubmitted);
    on<StoreMessageDismissed>(_onMessageDismissed);
  }

  final StoreRepository _repository;
  final SaveStoreUseCase _saveStore;

  StreamSubscription<StoreSettings>? _settings;

  Future<void> _onStarted(StoreStarted event, Emitter<StoreState> emit) async {
    await _settings?.cancel();
    _settings = _repository.watchSettings().listen(
      (settings) => add(StoreEvent.settingsUpdated(settings)),
      onError: (Object _) => add(const StoreEvent.loadFailed()),
    );
  }

  void _onSettingsUpdated(
    StoreSettingsUpdated event,
    Emitter<StoreState> emit,
  ) {
    final current = state;
    emit(
      current is StoreReady
          ? current.copyWith(settings: event.settings)
          : StoreState.ready(settings: event.settings),
    );
  }

  void _onLoadFailed(StoreLoadFailed event, Emitter<StoreState> emit) {
    final current = state;
    emit(
      current is StoreReady
          ? current.copyWith(errorMessage: StoreStrings.loadFailed)
          : const StoreState.failed(StoreStrings.loadFailed),
    );
  }

  Future<void> _onSubmitted(
    StoreSubmitted event,
    Emitter<StoreState> emit,
  ) async {
    final before = state;
    if (before is! StoreReady || before.isSaving) return;
    emit(before.copyWith(isSaving: true, isSaved: false, errorMessage: null));
    final result = await _saveStore(event.store);
    final current = state;
    if (current is! StoreReady) return;
    emit(switch (result) {
      Success() => current.copyWith(isSaving: false, isSaved: true),
      Error(:final error) => current.copyWith(
        isSaving: false,
        errorMessage: error.message,
      ),
    });
  }

  void _onMessageDismissed(
    StoreMessageDismissed event,
    Emitter<StoreState> emit,
  ) {
    final current = state;
    if (current is! StoreReady) return;
    emit(current.copyWith(isSaved: false, errorMessage: null));
  }

  @override
  Future<void> close() async {
    await _settings?.cancel();
    return super.close();
  }
}
