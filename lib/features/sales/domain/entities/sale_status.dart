/// Whether a sale stands or was voided — `sales.status`. The stored string is
/// the name.
///
/// A voided sale is never deleted: it keeps its number (BR-25), stays
/// consultable and is left out of revenue (BR-102).
enum SaleStatus { completed, voided }
