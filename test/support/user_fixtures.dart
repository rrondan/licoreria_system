import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/auth/user_role.dart';

/// A user with sensible defaults, overridable one field at a time.
User buildUser({
  String id = 'user-admin',
  String name = 'Rosa',
  UserRole role = UserRole.admin,
  bool isActive = true,
  int createdAt = 1,
  int updatedAt = 1,
  int? deletedAt,
}) => User(
  id: id,
  name: name,
  role: role,
  isActive: isActive,
  createdAt: createdAt,
  updatedAt: updatedAt,
  deletedAt: deletedAt,
);

/// The shopkeeper, signed in.
CurrentUser signedInAdmin() => CurrentUser()..signIn(buildUser());

/// The assistant, signed in.
CurrentUser signedInAssistant() => CurrentUser()
  ..signIn(
    buildUser(id: 'user-assistant', name: 'Luis', role: UserRole.assistant),
  );
