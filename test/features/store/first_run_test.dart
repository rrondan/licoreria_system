import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/credential_hasher.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/database/store_cutoff.dart';
import 'package:licoreria_system/core/datasources/pin_check_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/navigation/app_router.dart';
import 'package:licoreria_system/core/store/store_presence.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/store/data/datasources/store_local_data_source.dart';
import 'package:licoreria_system/features/store/data/repositories/store_repository_impl.dart';
import 'package:licoreria_system/features/store/domain/usecases/save_store_usecase.dart';
import 'package:licoreria_system/features/users/data/datasources/users_local_data_source.dart';
import 'package:licoreria_system/features/users/data/repositories/users_repository_impl.dart';
import 'package:licoreria_system/features/users/domain/entities/admin_with_recovery_code.dart';
import 'package:licoreria_system/features/users/domain/entities/first_admin_draft.dart';
import 'package:licoreria_system/features/users/domain/usecases/create_first_admin_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/prepare_first_admin_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/recover_admin_pin_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/start_session_usecase.dart';

import '../../support/fake_clock.dart';
import '../../support/store_fixtures.dart';
import '../../support/test_database.dart';

/// F10 over the real use cases and database, closing the app on every step. It
/// spans the store, the users and the router, so it mirrors no file of `lib/`.
void main() {
  late AppDatabase db;

  setUp(() => db = openTestDatabase());

  tearDown(() => db.close());

  test('F10: closing the app on any step reopens on the first one not saved, '
      'and the code on paper is the one that works', () async {
    // A new install: no users, so sign-in goes to the setup.
    var app = await _App.launch(db);
    expect(await app.users, isEmpty);
    expect(app.setupOpensOn, '/setup/store');

    // Closed with the form open: nothing was saved.
    app = await _App.launch(db);
    expect(app.setupOpensOn, '/setup/store');
    expect((await app.saveStore(buildStore())).errorOrNull, isNull);
    expect(app.setupOpensOn, '/setup');

    // Closed on the administrator, and then with a code on screen that nobody
    // wrote down: she is still to be created.
    app = await _App.launch(db);
    expect(app.setupOpensOn, '/setup');
    final lost = await app.prepare();
    app = await _App.launch(db);
    expect(await app.users, isEmpty);
    expect(app.setupOpensOn, '/setup');

    // This time she writes it down.
    final kept = await app.prepare();
    expect(kept.recoveryCode, isNot(lost.recoveryCode));
    final admin = (await app.createFirstAdmin(kept)).dataOrNull!;
    await StartSessionUseCase(app.currentUser)(admin);
    expect(app.redirect('/setup'), setupEndLocation);

    // From now on it is a normal start, and the paper opens the door.
    app = await _App.launch(db);
    expect(app.redirect('/'), '/sign-in');
    expect((await app.recover(lost)).errorOrNull?.code, 'BR-116');
    expect((await app.recover(kept)).errorOrNull, isNull);
  });
}

/// The app as `main()` wires it, each time it opens on [db].
class _App {
  _App(AppDatabase db, this.presence) {
    final clock = FakeClock();
    _users = UsersRepositoryImpl(
      UsersLocalDataSource(db, clock, OutboxWriter(db, clock)),
      PinCheckLocalDataSource(db, clock),
      CredentialHasher(),
    );
    saveStore = SaveStoreUseCase(
      StoreRepositoryImpl(StoreLocalDataSource(db, clock)),
      currentUser,
      presence,
    );
  }

  static Future<_App> launch(AppDatabase db) async =>
      _App(db, StorePresence(isSetUp: await db.hasStore()));

  final StorePresence presence;
  final CurrentUser currentUser = CurrentUser();
  late final UsersRepositoryImpl _users;
  late final SaveStoreUseCase saveStore;

  Future<List<User>> get users => _users.watchUsers().first;

  String? redirect(String location) =>
      appRedirect(currentUser, presence, location);

  /// Where `/setup` ends up.
  String get setupOpensOn => redirect('/setup') ?? '/setup';

  Future<FirstAdminDraft> prepare() async {
    final prepared = await PrepareFirstAdminUseCase(_users)(
      const PrepareFirstAdminParams(name: 'Rosa', pin: '1234'),
    );
    return prepared.dataOrNull!;
  }

  CreateFirstAdminUseCase get createFirstAdmin =>
      CreateFirstAdminUseCase(_users);

  Future<Result<AdminWithRecoveryCode, AppError>> recover(
    FirstAdminDraft draft,
  ) => RecoverAdminPinUseCase(_users)(
    RecoverAdminPinParams(recoveryCode: draft.recoveryCode, newPin: '4321'),
  );
}
