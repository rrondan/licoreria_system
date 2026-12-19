import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';

/// INV-01's promotion, written once: when the default packaging is set aside,
/// the active packaging of smallest factor takes its place.
///
/// Read by `CatalogLocalDataSource.setPackagingActive`, against the rows
/// stored, and by the product form, against its draft, so she sees the new
/// default before she saves (D46.2, decided by the owner on 2026-12-18).
abstract final class PackagingDefaultRule {
  /// The packaging that becomes the default: `null` when an active packaging
  /// already is one, or when none is active. INV-03 keeps active factors
  /// apart, so the smallest is never a tie.
  static Packaging? successor(Iterable<Packaging> packagings) {
    final active = [
      for (final packaging in packagings)
        if (packaging.isActive && packaging.deletedAt == null) packaging,
    ];
    if (active.isEmpty || active.any((p) => p.isDefault)) return null;
    return active.reduce((a, b) => b.factor < a.factor ? b : a);
  }
}
