import 'package:drift/drift.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';

/// Maps `cash_movements.type` to [CashMovementType].
///
/// `textEnum` would store the Dart names (`cashDeposit`, `voidSale`), which the
/// column's `CHECK` rejects: the stored values are the lexicon's snake_case,
/// and `void` cannot be a Dart name at all. The column stays `TEXT`; only the
/// Dart side changes, so the schema does not.
class CashMovementTypeConverter
    extends TypeConverter<CashMovementType, String> {
  const CashMovementTypeConverter();

  @override
  CashMovementType fromSql(String fromDb) =>
      CashMovementType.fromStored(fromDb);

  @override
  String toSql(CashMovementType value) => value.stored;
}
