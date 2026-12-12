import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/core/tab/tab_limit.dart';

part 'tab_customer.freezed.dart';

/// A customer allowed a tab, as checkout picks one — BR-80.
///
/// In `core/` because the sales feature needs it and does not import the
/// customers one (CLAUDE.md, Architecture).
@freezed
sealed class TabCustomer with _$TabCustomer {
  const factory TabCustomer({
    required String id,
    required String name,

    /// Tells two customers with the same name apart.
    required String? phone,

    /// Céntimos they owe. Negative when it is in their favour (BR-83).
    required int balance,

    /// Céntimos, `0` for none (BR-82).
    required int creditLimit,
  }) = _TabCustomer;

  const TabCustomer._();

  /// What they will owe with [charge] more.
  int balanceWith(int charge) => balance + charge;

  /// BR-82: charging [charge] would go over their limit.
  bool exceedsLimitWith(int charge) =>
      TabLimit.isExceeded(balance: balanceWith(charge), limit: creditLimit);
}
