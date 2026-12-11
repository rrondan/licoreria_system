import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/features/sales/domain/entities/packaging_deposit.dart';

part 'deposit_charge.freezed.dart';

/// One returnable type across the whole cart: how many leave, how many came
/// back, and the deposits charged for the rest — BR-32, BR-33, BR-35.
///
/// One per returnable type, never one combined deposit (BR-35). The cart adds
/// up every line that carries the type, so a crate and six loose bottles of the
/// same returnable make one bottle deposit line.
@freezed
sealed class DepositCharge with _$DepositCharge {
  const factory DepositCharge({
    required PackagingDeposit deposit,

    /// How many leave the store full.
    required int carried,

    /// How many empties the customer handed over (exchange).
    required int exchanged,
  }) = _DepositCharge;

  const DepositCharge._();

  /// How many deposits are charged.
  int get charged => carried - exchanged;

  int get subtotal => charged * deposit.deposit;
}
