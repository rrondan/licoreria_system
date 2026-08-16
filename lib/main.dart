import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_theme.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/catalog_page.dart';

Future<void> main() async {
  // Required before `configureDependencies`, because the database module resolves
  // the application documents directory through a platform channel.
  WidgetsFlutterBinding.ensureInitialized();

  // Before `runApp` — ADR-0005, rule 2. The database is `@preResolve`, so a failure
  // to open it happens here rather than in the middle of a sale.
  await configureDependencies();

  runApp(const LicoreriaApp());
}

/// The application shell.
///
/// **There is no router yet.** ADR-0013 requires every screen to be declared in a
/// `GoRouter` and it is right, but routing is not in this phase's scope and Phase 0
/// has exactly one screen. Wiring a router with a single route would be building the
/// mechanism without the problem it solves. It arrives with the second screen, which
/// is Phase 1 — noted as a deliberate omission rather than an oversight.
///
/// Also absent, and for the same reason: the rotating file logger of ADR-0020 and the
/// `AppConfig` of ADR-0014. Both are listed as Phase 0 deliverables by their own
/// ADRs and by neither `roadmap.md` nor this session's scope.
class LicoreriaApp extends StatelessWidget {
  const LicoreriaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: CatalogStrings.pageTitle,
      theme: AppTheme.lightTheme,
      debugShowCheckedModeBanner: false,
      home: const CatalogPage(),
    );
  }
}
