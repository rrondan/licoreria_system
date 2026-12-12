import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:licoreria_system/core/boleta/boleta_book.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/sales/domain/entities/selling_status.dart';
import 'package:licoreria_system/features/sales/domain/repositories/sales_repository.dart';

/// Follows the open session's [SellingStatus] for a bloc of the sales
/// feature: the counter and the Ventas tab. Written once (PR #11 review,
/// suggestion 8); each bloc names the events it turns the stream into.
///
/// It follows the [BoletaBook] too, which the same two blocs need (BR-41).
mixin SellingStatusWatch<E, S> on Bloc<E, S> {
  StreamSubscription<SellingStatus>? _statusSubscription;
  StreamSubscription<BoletaBook>? _bookSubscription;

  /// Where the status is read from.
  SalesRepository get statusSource;

  /// The event that carries a new status into the bloc.
  E statusUpdated(SellingStatus status);

  /// The event for a status that could not be read: shown, not swallowed
  /// (D6.4's lesson).
  E statusFailed();

  /// The event that carries the Boleta book into the bloc.
  E boletaBookUpdated(BoletaBook book);

  /// (Re)subscribes to the Boleta book.
  void watchBoletaBook() {
    unawaited(_bookSubscription?.cancel());
    _bookSubscription = statusSource.watchBoletaBook().listen(
      (book) => add(boletaBookUpdated(book)),
      onError: (Object _) => add(statusFailed()),
    );
  }

  /// (Re)subscribes to the session: the first emission reads it afresh.
  void watchSellingStatus() {
    unawaited(_statusSubscription?.cancel());
    _statusSubscription = statusSource.watchSellingStatus().listen(
      (status) => add(statusUpdated(status)),
      onError: (Object _) => add(statusFailed()),
    );
  }

  /// A refusal saying the session changed under the screen — none open
  /// (BR-20), or one past its business day (BR-76) — reads it again, so the
  /// buttons turn off and say why (PR #10 review, suggestion 6). The stream
  /// re-reads only when a table is written, and the clock is not a table.
  void rewatchSellingStatusAfter(AppError error) {
    if (error.code case 'BR-20' || 'BR-76') watchSellingStatus();
  }

  @override
  Future<void> close() async {
    await _statusSubscription?.cancel();
    await _bookSubscription?.cancel();
    return super.close();
  }
}
