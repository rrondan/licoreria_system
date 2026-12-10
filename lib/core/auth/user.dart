import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/core/auth/user_role.dart';

part 'user.freezed.dart';

/// A person who signs in with their own PIN — ADR-0036.
///
/// Lives in `core/` rather than in the `users` feature because every feature asks
/// who is signed in: the catalog hides its editor from the assistant, and sales and
/// cash record who did what (BR-112). Features never import each other, so the
/// shared type moves up.
///
/// **It carries no credentials.** The PIN hash and salt and the recovery pair stay
/// in the `users` row and in `data/`; nothing above the datasource ever holds them.
/// That is why this is not a `@UseRowClass` entity like the catalog's: the row has
/// four columns this type deliberately leaves out.
@freezed
sealed class User with _$User {
  const factory User({
    required String id,
    required String name,
    required UserRole role,

    /// Someone who leaves is deactivated, not deleted: their sales keep pointing
    /// at them. An inactive user cannot sign in.
    required bool isActive,
    required int createdAt,
    required int updatedAt,
    required int? deletedAt,
  }) = _User;

  const User._();

  bool get isAdmin => role == UserRole.admin;
}
