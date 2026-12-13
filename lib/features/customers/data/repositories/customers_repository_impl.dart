import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/cash/selling_status.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/repositories/base_repository.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/customers/data/datasources/customers_local_data_source.dart';
import 'package:licoreria_system/features/customers/domain/entities/customer.dart';
import 'package:licoreria_system/features/customers/domain/entities/tab_movement.dart';
import 'package:licoreria_system/features/customers/domain/repositories/customers_repository.dart';

/// The customers behind their contract. Each command is one datasource
/// transaction; this class wraps it in `Result` and re-propagates (ADR-0006).
@LazySingleton(as: CustomersRepository)
class CustomersRepositoryImpl extends BaseRepository
    implements CustomersRepository {
  const CustomersRepositoryImpl(this._dataSource);

  final CustomersLocalDataSource _dataSource;

  @override
  Stream<List<Customer>> watchCustomers() =>
      distinctList(_dataSource.watchCustomers());

  @override
  Stream<List<TabMovement>> watchTab(String customerId) =>
      distinctList(_dataSource.watchTab(customerId));

  @override
  Stream<SellingStatus> watchSellingStatus() =>
      _dataSource.watchSellingStatus().distinct();

  @override
  Future<Result<Customer, AppError>> saveCustomer({
    required String? id,
    required String name,
    required String? phone,
    required bool tabEnabled,
    required int creditLimit,
    required String? notes,
  }) => guard(
    () => _dataSource.saveCustomer(
      id: id,
      name: name,
      phone: phone,
      tabEnabled: tabEnabled,
      creditLimit: creditLimit,
      notes: notes,
    ),
  );

  @override
  Future<Result<void, AppError>> recordPayment({
    required String customerId,
    required int amount,
    required PaymentMethod method,
    required String userId,
  }) => guard(
    () => _dataSource.recordPayment(
      customerId: customerId,
      amount: amount,
      method: method,
      userId: userId,
    ),
  );

  @override
  Future<Result<void, AppError>> recordPriorDebt({
    required String customerId,
    required int amount,
    required String notes,
    required String userId,
  }) => guard(
    () => _dataSource.recordPriorDebt(
      customerId: customerId,
      amount: amount,
      notes: notes,
      userId: userId,
    ),
  );

  @override
  Future<Result<void, AppError>> voidMovement({
    required String movementId,
    required String reason,
    required String userId,
    required bool mayVoidOthers,
    required bool mayManageCustomers,
    required bool allowOverdraw,
  }) => guard(
    () => _dataSource.voidMovement(
      movementId: movementId,
      reason: reason,
      userId: userId,
      mayVoidOthers: mayVoidOthers,
      mayManageCustomers: mayManageCustomers,
      allowOverdraw: allowOverdraw,
    ),
  );
}
