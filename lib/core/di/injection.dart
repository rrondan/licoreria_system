import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/database_opener.dart';
import 'package:licoreria_system/core/di/injection.config.dart';

/// The single container — ADR-0005.
///
/// **Flat, with no scopes, no `@Named` and no environments.** One user on one PC does
/// not justify any of them, and the reference project's 73 registrations across 9
/// features managed without a single `pushNewScope`, which is the evidence the rule
/// rests on.
///
/// Lifecycles, by component type (rule 3):
///
/// - `@lazySingleton` — repositories, datasources, services.
/// - `@singleton` + `@preResolve` — the database, which must be open before the first
///   frame. Its failures then happen at startup rather than mid-sale.
/// - `@injectable` (factory) — **every BLoC**, so no screen inherits another's state.
///
/// `getIt` is called from the composition root only: `main()` and a page's
/// `BlocProvider`. Not from widgets, not from the router, and never from `domain/`.
/// The reference project broke this exact rule inside its router's `redirect`, which
/// runs on every navigation.
final GetIt getIt = GetIt.instance;

/// Wires the graph. Called from `main()` **before** `runApp` (rule 2).
@InjectableInit(
  initializerName: 'init',
  // Consistent with ADR-0001 rule 5. The reference project declared the opposite
  // here while its own documentation required absolute imports — a contradiction
  // that survived because nothing checked it.
  preferRelativeImports: false,
  asExtension: true,
)
Future<void> configureDependencies() => getIt.init();

/// Where the third-party singletons are registered.
///
/// The database is `@preResolve` because `openAppDatabase` is asynchronous — it
/// resolves the visible data folder, takes the pre-migration backup and then opens —
/// and because a POS that reaches its first frame without a database has nothing to
/// show anyway.
@module
abstract class DatabaseModule {
  @preResolve
  @singleton
  Future<AppDatabase> database() => openAppDatabase();
}
