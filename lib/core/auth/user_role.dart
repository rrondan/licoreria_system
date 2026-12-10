/// The two roles of ADR-0036 and BR-110.
///
/// Stored as `TEXT` in `users.role`, by [name] — `'admin'` and `'assistant'` — and
/// checked there by a `CHECK`. The names are the column values; renaming one is a
/// migration, not a refactor.
enum UserRole {
  /// The shopkeeper. Can do everything.
  admin,

  /// Whoever covers the counter. Sells, voids, moves cash and closes the session;
  /// does not edit the catalog, see reports or record purchases on their own.
  assistant;

  /// The role stored in [value]. Throws on anything else: the `CHECK` on the
  /// column makes that unreachable, and a silent default would be the worst way
  /// to find out it was not.
  static UserRole fromName(String value) =>
      values.firstWhere((role) => role.name == value);
}
