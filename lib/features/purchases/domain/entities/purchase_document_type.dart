/// The supplier's document a purchase came with — `purchases.document_type`.
///
/// Stored as `TEXT` with a `CHECK`, never as an index; [stored] is the value
/// in the database (`docs/product/lexicon.md`).
enum PurchaseDocumentType {
  none('none'),
  invoice('invoice'),
  boleta('boleta'),
  deliveryNote('delivery_note');

  const PurchaseDocumentType(this.stored);

  final String stored;
}
