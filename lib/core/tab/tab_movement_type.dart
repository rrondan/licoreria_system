/// What a tab movement does to the balance — `tab_movements.type`, stored by
/// name.
enum TabMovementType {
  /// It adds to what the customer owes: a sale on the tab, or what they owed
  /// before the system (BR-84).
  charge,

  /// It takes from it (BR-83).
  payment,
}
