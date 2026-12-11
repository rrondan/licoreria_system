import 'package:freezed_annotation/freezed_annotation.dart';

part 'packaging_deposit.freezed.dart';

/// One returnable a packaging carries, with its deposit — BR-30, BR-31.
///
/// A crate of 12 carries two: 12 bottles and 1 crate. Read from
/// `packaging_returnables`, with the returnable's packaging of factor 1, whose
/// price is the deposit (BR-30).
@freezed
sealed class PackagingDeposit with _$PackagingDeposit {
  const factory PackagingDeposit({
    /// The returnable product: the bottle, or the crate.
    required String returnableProductId,

    /// Its packaging of factor 1, the one a deposit line is recorded against.
    required String returnablePackagingId,

    /// Snapshots for the deposit line (`sale_lines.product_name`,
    /// `packaging_name`).
    required String returnableName,
    required String returnablePackagingName,

    /// How many of this returnable one unit of the packaging carries.
    required int quantity,

    /// The deposit for one returnable, in céntimos.
    required int deposit,

    /// The returnable's average cost, snapshotted on the deposit line.
    required int averageCost,
  }) = _PackagingDeposit;
}
