import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/design_system/theme/app_theme.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/core/logging/app_logger.dart';
import 'package:licoreria_system/core/navigation/app_router.dart';
import 'package:licoreria_system/core/startup/startup_failure_app.dart';
import 'package:licoreria_system/core/store/store_presence.dart';
import 'package:licoreria_system/features/backup/domain/usecases/automatic_backup.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/license/domain/usecases/license_watch.dart';
import 'package:licoreria_system/features/printing/domain/usecases/print_queue_worker.dart';

Future<void> main() async {
  // Wraps everything, including `configureDependencies` itself: a failure while
  // wiring the DI graph is exactly the kind of startup failure ADR-0020 rule 4
  // exists to catch, and it happens before `AppLogger` is registered. `_report`
  // below falls back to `stderr` for that window.
  await runZonedGuarded(() async {
    // Required before `configureDependencies`, because the database and
    // logging modules resolve the application documents directory through a
    // platform channel.
    WidgetsFlutterBinding.ensureInitialized();

    FlutterError.onError = (details) {
      _report(details.exceptionAsString(), details.stack);
      FlutterError.presentError(details);
    };

    runApp(await launch());
  }, (error, stackTrace) => _report(error.toString(), stackTrace));
}

/// Wires the container and starts the app or, if either fails, the window that
/// says so: with nothing to run there would be no window at all.
@visibleForTesting
Future<Widget> launch() async {
  try {
    // Before `runApp` — ADR-0005, rule 2. The database and the logger are both
    // `@preResolve`, so a failure to open either happens here rather than in
    // the middle of a sale.
    await configureDependencies();
    return await startApp(getIt);
  } catch (error, stackTrace) {
    _report(error.toString(), stackTrace);
    return StartupFailureApp(error: error);
  }
}

/// The app as [container] wires it, with the print queue already draining, the
/// automatic copies watching and the license being checked.
///
/// Apart from `main()` so a test can check that the three are started: without
/// the first every ticket would stay in the queue, without the second there would
/// be no copies, without the third a corrected clock would not be noticed, and
/// nothing else would fail (PR #12 review, 7).
@visibleForTesting
Future<LicoreriaApp> startApp(GetIt container) async {
  // The print queue drains from here on, whoever is signed in (ADR-0027):
  // receipts left over from a crash, or from a printer that was off, print
  // now. It never throws: a queue that cannot be read shows on the dark
  // bar, it does not keep the app from opening.
  await container<PrintQueueWorker>().start();

  // It only starts watching: a copy that is due is made while the app is
  // already in use (BR-123).
  await container<AutomaticBackup>().start();

  // It does not wait for the first check either (BR-128): the days are noted
  // also with nobody signed in.
  await container<LicenseWatch>().start();

  // The router needs the signed-in user and whether the store is set up, and
  // this is the composition root: the one place that may resolve them from the
  // container.
  return LicoreriaApp(
    router: buildAppRouter(
      container<CurrentUser>(),
      container<StorePresence>(),
    ),
  );
}

/// Writes an uncaught error to the log, falling back to `stderr` if it fires
/// before `getIt` has finished wiring — ADR-0020 rule 4: a crash must leave a
/// trace even in the narrow window before its own destination exists.
void _report(String message, StackTrace? stackTrace) {
  if (getIt.isRegistered<AppLogger>()) {
    getIt<AppLogger>().e(
      'Uncaught error',
      error: message,
      stackTrace: stackTrace,
    );
  } else {
    // ignore: avoid_print
    print('Uncaught error before the logger was ready: $message\n$stackTrace');
  }
}

/// The application shell.
///
/// `GoRouter` is the only navigation mechanism from Phase 1 on (ADR-0013): the
/// second screen — the product form — is what forces it, per the ADR's own note
/// that the concrete visual shell (sidebar, top menu, tabs) is a Phase 2 decision
/// and does not block adopting the router now.
class LicoreriaApp extends StatelessWidget {
  const LicoreriaApp({required this.router, super.key});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: CatalogStrings.pageTitle,
      theme: AppTheme.lightTheme,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
    );
  }
}
