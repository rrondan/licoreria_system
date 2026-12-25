import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/license/licensing.dart';
import 'package:meta/meta.dart';

/// Works the license out again every [_interval] while the app is open —
/// BR-128. The days go by and a clock is corrected with nothing written, so
/// no stream would say it.
///
/// Started once, by `main()`, after the container is wired. Also with nobody
/// signed in: the day was used all the same.
@lazySingleton
class LicenseWatch {
  LicenseWatch(this._licensing);

  final Licensing _licensing;

  static const Duration _interval = Duration(minutes: 1);

  Timer? _timer;

  /// **Nothing waits for the check**: a failure is a status, and does not keep
  /// the app from opening.
  Future<void> start() async {
    await stop();
    _timer = Timer.periodic(_interval, (_) => unawaited(_licensing.check()));
    unawaited(_licensing.check());
  }

  /// The app never stops it.
  @visibleForTesting
  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
  }
}
