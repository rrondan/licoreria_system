/// Whether a cash session is still taking money — `cash_sessions.status`.
///
/// Stored as `TEXT` by [name], and checked there by a `CHECK`. At most one
/// session is [open] in the whole table (INV-15, BR-70).
enum CashSessionStatus {
  open,

  /// Counted and closed. INV-17 makes the count, the variance and who closed it
  /// mandatory from this state on.
  closed,
}
