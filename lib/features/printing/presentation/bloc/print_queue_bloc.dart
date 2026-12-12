import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job.dart';
import 'package:licoreria_system/features/printing/domain/repositories/print_queue_repository.dart';

part 'print_queue_bloc.freezed.dart';
part 'print_queue_event.dart';
part 'print_queue_state.dart';

/// The receipts not printed yet, on the shell's dark bar — BR-91: a failure
/// stays in sight until it is resolved.
///
/// Retrying only puts the failed prints back in the queue; the worker sees
/// them and sends them (ADR-0027).
@injectable
class PrintQueueBloc extends Bloc<PrintQueueEvent, PrintQueueState> {
  PrintQueueBloc(this._queue) : super(const PrintQueueState.loading()) {
    on<PrintQueueOpened>(_onOpened);
    on<PrintQueueJobsUpdated>(_onJobsUpdated);
    on<PrintQueueLoadFailed>(_onLoadFailed);
    on<PrintQueueRetryRequested>(_onRetryRequested);
    on<PrintQueueDiscardRequested>(_onDiscardRequested);
  }

  final PrintQueueRepository _queue;

  StreamSubscription<List<PrintJob>>? _subscription;

  Future<void> _onOpened(
    PrintQueueOpened event,
    Emitter<PrintQueueState> emit,
  ) async {
    await _subscription?.cancel();
    _subscription = _queue.watchUnprinted().listen(
      (jobs) => add(PrintQueueEvent.jobsUpdated(jobs)),
      // A failed read is shown, not swallowed (D6.4's lesson).
      onError: (Object _) => add(const PrintQueueEvent.loadFailed()),
    );
  }

  void _onJobsUpdated(
    PrintQueueJobsUpdated event,
    Emitter<PrintQueueState> emit,
  ) => emit(PrintQueueState.ready(jobs: event.jobs));

  void _onLoadFailed(
    PrintQueueLoadFailed event,
    Emitter<PrintQueueState> emit,
  ) => emit(const PrintQueueState.failed(PrintingStrings.queueNotRead));

  Future<void> _onRetryRequested(
    PrintQueueRetryRequested event,
    Emitter<PrintQueueState> emit,
  ) => _run(emit, _queue.retryFailed);

  Future<void> _onDiscardRequested(
    PrintQueueDiscardRequested event,
    Emitter<PrintQueueState> emit,
  ) => _run(emit, () => _queue.discard(event.id));

  Future<void> _run(
    Emitter<PrintQueueState> emit,
    Future<Result<void, AppError>> Function() command,
  ) async {
    final result = await command();
    final current = state;
    if (current is! PrintQueueReady) return;
    emit(
      current.copyWith(
        errorMessage: result is Error ? PrintingStrings.queueNotUpdated : null,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
