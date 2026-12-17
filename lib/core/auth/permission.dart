import 'package:licoreria_system/core/auth/user_role.dart';

/// What a role may do — ADR-0036 decision 2: a fixed list in code, not a table.
///
/// Only the denied areas are listed. Everything not here — selling, voiding a sale
/// of their own from the current session, withdrawals and deposits, opening and
/// closing the cash session — is open to both roles (BR-110), so it needs no
/// permission to check.
enum Permission {
  /// The catalog editor: products, packagings, prices, categories, bulk load,
  /// deactivating, counting a product's stock (BR-65), and recording a stock
  /// exit: shrinkage, own use or an external withdrawal (BR-62). BR-114's
  /// mid-sale creation is the exception and is not gated by this permission.
  editCatalog,

  /// Reports, costs and margins.
  viewReports,

  /// Recording a purchase without the administrator typing her PIN on the spot
  /// (BR-115).
  recordPurchases,

  /// Adding users, changing PINs, deactivating.
  manageUsers,

  /// Voiding a sale someone else recorded. Both roles void their own (BR-24);
  /// only the administrator voids the others' (BR-110, decided 2026-12-10).
  voidOthersSales,

  /// Registering and editing customers, allowing them a tab and setting its
  /// limit (BR-80), and recording or voiding what they owed before the system
  /// (BR-84). Decided 2026-12-12.
  manageCustomers,

  /// Voiding a tab payment someone else took (BR-83, decided 2026-12-12).
  voidOthersTabPayments,

  /// Choosing the receipt printer and printing its test page (F10, decided
  /// 2026-12-11). A setting of the PC, not of a sale.
  configurePrinter,

  /// Correcting the store's data (BR-121, decided 2026-12-12).
  editStore,

  /// Copying the database by hand and to a USB stick, which takes the business's
  /// data away (BR-126, decided 2026-12-13). The automatic copies need nobody.
  manageBackups,

  /// Registering and editing suppliers (BR-127, decided 2026-12-16). The
  /// authorized assistant still chooses one on the purchase.
  manageSuppliers,
}

/// The whole permission model, as a pure function of the role.
extension RolePermissions on UserRole {
  bool can(Permission permission) => switch (this) {
    UserRole.admin => true,
    UserRole.assistant => switch (permission) {
      Permission.editCatalog => false,
      Permission.viewReports => false,
      Permission.recordPurchases => false,
      Permission.manageUsers => false,
      Permission.voidOthersSales => false,
      Permission.manageCustomers => false,
      Permission.voidOthersTabPayments => false,
      Permission.configurePrinter => false,
      Permission.editStore => false,
      Permission.manageBackups => false,
      Permission.manageSuppliers => false,
    },
  };
}
