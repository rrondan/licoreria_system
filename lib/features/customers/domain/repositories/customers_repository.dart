import 'package:licoreria_system/core/cash/selling_status.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/customers/domain/entities/customer.dart';
import 'package:licoreria_system/features/customers/domain/entities/tab_movement.dart';

/// The customers and their tabs — F9, BR-80 to BR-84.
abstract interface class CustomersRepository {
  /// Every customer with what they owe, by name. Re-emits when one, or their
  /// balance, changes.
  Stream<List<Customer>> watchCustomers();

  /// The history of customer [customerId], newest first, the voided movements
  /// included. Re-emits when it, or the open session, changes.
  Stream<List<TabMovement>> watchTab(String customerId);

  /// Whether a payment can be taken or voided right now (BR-83, BR-76). It
  /// does not re-emit because time passed: listen again to read it afresh.
  Stream<SellingStatus> watchSellingStatus();

  /// Registers a customer, or edits [id]. The balance is never written here:
  /// it follows the movements (INV-22).
  Future<Result<Customer, AppError>> saveCustomer({
    required String? id,
    required String name,
    required String? phone,
    required bool tabEnabled,
    required int creditLimit,
    required String? notes,
  });

  /// Records what a customer pays of their tab, with its cash movement when it
  /// is cash (BR-81, BR-83).
  ///
  /// Refused with code `BR-83` when it is more than they owe, `BR-20` with no
  /// session open and `BR-76` when the open one is from an earlier business
  /// day. Each is checked inside the transaction.
  Future<Result<void, AppError>> recordPayment({
    required String customerId,
    required int amount,
    required PaymentMethod method,
    required String userId,
  });

  /// Records what a customer owed before the system (BR-84): no cash, no
  /// stock, and no session needed.
  Future<Result<void, AppError>> recordPriorDebt({
    required String customerId,
    required int amount,
    required String notes,
    required String userId,
  });

  /// Voids a payment, taking its cash back out of the drawer, or what was owed
  /// before. It stays in the history and leaves the balance.
  ///
  /// A payment follows the rules of a sale (BR-24): refused with code `BR-83`
  /// when it is not of the open session, `BR-20`, `BR-76`, `BR-110` when
  /// someone else took it and not [mayVoidOthers], and `BR-77` when the drawer
  /// should hold less than its cash, unless [allowOverdraw]. What was owed
  /// before is refused with `BR-113` unless [mayManageCustomers], and a sale's
  /// charge with `BR-24`: it goes with its sale.
  Future<Result<void, AppError>> voidMovement({
    required String movementId,
    required String reason,
    required String userId,
    required bool mayVoidOthers,
    required bool mayManageCustomers,
    required bool allowOverdraw,
  });
}
