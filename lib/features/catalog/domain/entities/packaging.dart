import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';

part 'packaging.freezed.dart';

/// How a product is bought and sold — *"presentación"*.
///
/// Never `Presentation`: that name collides with the `presentation/` layer, and a
/// `PresentationRepository` sitting in `domain/` would be unreadable. The glossary
/// lists it first among the ten false friends.
///
/// **Price lives here, not on the product** (BR-02). Selling the unit at S/4.00 and
/// the crate of 12 at S/45.00 is not a discount and not a derivation from the
/// factor: they are two independent prices. A product has one to many packagings.
///
/// Single type for row and entity (ADR-0023); every field `required`, nullables
/// included.
@freezed
sealed class Packaging with _$Packaging {
  const factory Packaging({
    required String id,
    required String productId,

    /// Shopkeeper-entered content, in Spanish: `Unidad`, `Six-pack`,
    /// `Paquete x15`, `Jaba x12`. Data, not an identifier.
    required String name,

    /// Base units contained. The loose unit has factor 1; the crate of 12 has
    /// factor 12. At least one packaging with factor 1 must exist — INV-02 — and
    /// no two active packagings of a product share a factor — INV-03.
    required int factor,

    /// **Nullable on purpose.** Most shrink-wrapped packs the store receives carry
    /// no barcode of their own: only the individual bottle has an EAN-13 (BR-03).
    /// When present it is unique among live packagings (INV-04), because a scan
    /// that matched two of them would be a data error (BR-04).
    required String? barcode,

    /// Céntimos, the total price of the packaging **at ambient temperature**.
    /// Mandatory unless the packaging is purchase-only — INV-09.
    required int? price,

    /// Céntimos, **absolute for this packaging** and not per unit.
    ///
    /// It does not scale with [factor]: a chilled bottle may add S/1.00 and a
    /// chilled crate S/5.00, not S/12.00 (BR-16). Chilling is charged per
    /// operation. Non-null only if the product is chillable — INV-05.
    required int? chilledSurcharge,

    required PackagingType type,

    /// The packaging used when a barcode is scanned without choosing one (BR-05).
    /// At most one per active product — INV-01.
    required bool isDefault,

    required bool isActive,
    required int createdAt,
    required int updatedAt,
    required int? deletedAt,
  }) = _Packaging;

  const Packaging._();

  /// The price a customer pays for one of these, chilled or not.
  ///
  /// The surcharge is added here and stored apart on the sale line rather than
  /// folded into the price (BR-18), so the store can report how much revenue comes
  /// from selling chilled alone. This getter computes; it does not persist.
  int? priceWhen({required bool chilled}) {
    final base = price;
    if (base == null) return null;
    if (!chilled) return base;
    return base + (chilledSurcharge ?? 0);
  }

  /// Whether the chilled toggle should be offered for this packaging.
  ///
  /// BR-17 puts the product's `isChillable` in charge of visibility, and adds that
  /// a packaging with a null or zero surcharge does not offer it either — which is
  /// the seeded `Paquete x15` of Agua Cielo, a chillable product whose pack is not
  /// sold cold. The product half of the condition is not knowable from here, so
  /// this getter answers only the packaging half.
  bool get offersChilling => (chilledSurcharge ?? 0) > 0;
}
