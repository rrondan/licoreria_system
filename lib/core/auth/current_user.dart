import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';

/// Who is signed in right now — ADR-0036 decision 3.
///
/// **In-memory only.** Nothing here is persisted: closing the app signs everyone
/// out, and the next start asks for a PIN again (BR-111). It is never written to
/// `shared_preferences` (ADR-0021 rule 5).
///
/// Pure Dart on purpose. Use cases read it to check the role — the second line of
/// BR-113, behind the hidden buttons — and `domain/` cannot import Flutter, so a
/// `ChangeNotifier` is out. The router adapts [changes] to a `Listenable` itself.
@lazySingleton
class CurrentUser {
  CurrentUser();

  final StreamController<User?> _changes = StreamController<User?>.broadcast();

  User? _value;

  /// `null` when nobody is signed in: at start, and after "Cambiar usuario".
  User? get value => _value;

  /// Every sign-in and sign-out, as it happens.
  Stream<User?> get changes => _changes.stream;

  bool get isSignedIn => _value != null;

  void signIn(User user) {
    _value = user;
    _changes.add(user);
  }

  /// "Cambiar usuario" — BR-111. The cash session, if one is open, stays open
  /// (BR-112): signing out is about who is at the counter, not about the drawer.
  void signOut() {
    _value = null;
    _changes.add(null);
  }

  /// Whether the signed-in user may do [permission]. Nobody signed in may do
  /// nothing.
  bool can(Permission permission) => _value?.role.can(permission) ?? false;

  /// The check a use case runs before a restricted command — BR-113's second
  /// line. `null` when allowed, otherwise the error to return.
  AppError? deny(Permission permission, {required String context}) {
    if (can(permission)) return null;
    return AppError.business(
      message: AppStrings.needsAdministrator,
      code: 'BR-113',
      context: context,
    );
  }

  @disposeMethod
  Future<void> dispose() => _changes.close();
}
