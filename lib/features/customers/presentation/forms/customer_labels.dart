import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/constants/payment_strings.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/customers/constants/customers_strings.dart';
import 'package:licoreria_system/features/customers/domain/entities/customer.dart';
import 'package:licoreria_system/features/customers/domain/entities/tab_movement.dart';

/// The words the Clientes screen builds from its data.
abstract final class CustomerLabels {
  /// "3 clientes · deben S/ 165.00 en total".
  static String summary({required int count, required int totalOwed}) => [
    if (count == 1)
      CustomersStrings.oneCustomer
    else
      AppStrings.replace(CustomersStrings.manyCustomers, {'count': '$count'}),
    if (totalOwed > 0)
      AppStrings.replace(CustomersStrings.totalOwed, {
        'amount': Money.format(totalOwed),
      }),
  ].join(AppStrings.detailSeparator);

  /// The word over a balance: what they owe, or what is theirs (BR-83).
  static String balance(int centimos) => switch (centimos) {
    > 0 => CustomersStrings.owes,
    0 => CustomersStrings.owesNothing,
    _ => CustomersStrings.inFavour,
  };

  /// What one not allowed a tab can still do with their balance (BR-80).
  static String tabNotAllowed(int centimos) => switch (centimos) {
    > 0 => CustomersStrings.tabNotAllowedOwing,
    0 => CustomersStrings.tabNotAllowed,
    _ => CustomersStrings.tabNotAllowedInFavour,
  };

  /// The limit, and whether it was passed (BR-82). `null` when there is
  /// nothing to say: not allowed a tab, "Sin límite" would read as if they
  /// could owe any amount.
  static String? limit(Customer customer) {
    if (!customer.tabEnabled && !customer.isOverLimit) return null;
    if (customer.creditLimit == 0) return CustomersStrings.noLimit;
    return AppStrings.replace(
      customer.isOverLimit
          ? CustomersStrings.overLimit
          : CustomersStrings.limit,
      {'limit': Money.format(customer.creditLimit)},
    );
  }

  /// What [customer] will owe once [movement] is voided: a sale voided after
  /// it was paid may have left a balance in their favour (BR-24).
  static String afterVoid(Customer customer, TabMovement movement) {
    final balance = movement.isPayment
        ? customer.tabBalance + movement.amount
        : customer.tabBalance - movement.amount;
    return AppStrings.replace(
      switch (balance) {
        > 0 => CustomersStrings.willOwe,
        0 => CustomersStrings.willOweNothing,
        _ => CustomersStrings.willBeInFavour,
      },
      {'name': customer.name, 'amount': Money.format(balance.abs())},
    );
  }

  static String movement(TabMovement movement) => switch (movement) {
    TabMovement(:final method?) => AppStrings.replace(
      CustomersStrings.movementPayment,
      {'method': PaymentStrings.of(method)},
    ),
    TabMovement(:final receiptNumber?) => AppStrings.replace(
      CustomersStrings.movementSale,
      {'number': '$receiptNumber'},
    ),
    _ => CustomersStrings.movementPriorDebt,
  };
}
