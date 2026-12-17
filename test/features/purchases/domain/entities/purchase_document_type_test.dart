import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_document_type.dart';

void main() {
  test('is stored as the four values of purchases.document_type', () {
    expect(PurchaseDocumentType.values.map((type) => type.stored), [
      'none',
      'invoice',
      'boleta',
      'delivery_note',
    ]);
  });
}
