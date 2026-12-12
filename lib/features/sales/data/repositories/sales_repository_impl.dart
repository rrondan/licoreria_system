import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/boleta/boleta_book.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/repositories/base_repository.dart';
import 'package:licoreria_system/core/tab/tab_customer.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/sales/data/datasources/sales_local_data_source.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/recorded_sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/entities/sellable_packaging.dart';
import 'package:licoreria_system/features/sales/domain/entities/selling_status.dart';
import 'package:licoreria_system/features/sales/domain/entities/session_sales.dart';
import 'package:licoreria_system/features/sales/domain/repositories/sales_repository.dart';

@LazySingleton(as: SalesRepository)
class SalesRepositoryImpl extends BaseRepository implements SalesRepository {
  const SalesRepositoryImpl(this._dataSource);

  final SalesLocalDataSource _dataSource;

  @override
  Stream<List<SellablePackaging>> watchSellablePackagings() =>
      distinctList(_dataSource.watchSellablePackagings());

  @override
  Stream<SellingStatus> watchSellingStatus() =>
      _dataSource.watchSellingStatus().distinct();

  @override
  Stream<BoletaBook> watchBoletaBook() =>
      _dataSource.watchBoletaBook().distinct();

  @override
  Stream<List<TabCustomer>> watchTabCustomers() =>
      distinctList(_dataSource.watchTabCustomers());

  @override
  Future<Result<RecordedSale, AppError>> recordSale({
    required Cart cart,
    required List<SalePayment> payments,
    required String userId,
    required Boleta? boleta,
    required String? customerId,
  }) => guard(
    () => _dataSource.recordSale(
      cart: cart,
      payments: payments,
      userId: userId,
      boleta: boleta,
      customerId: customerId,
    ),
  );

  @override
  Future<Result<void, AppError>> saveBoleta({
    required String saleId,
    required Boleta? boleta,
  }) => guard(() => _dataSource.saveBoleta(saleId: saleId, boleta: boleta));

  @override
  Stream<SessionSales?> watchSessionSales() =>
      _dataSource.watchSessionSales().distinct();

  @override
  Future<Result<void, AppError>> voidSale({
    required String saleId,
    required String reason,
    required String userId,
    required bool mayVoidOthers,
    required bool allowOverdraw,
  }) => guard(
    () => _dataSource.voidSale(
      saleId: saleId,
      reason: reason,
      userId: userId,
      mayVoidOthers: mayVoidOthers,
      allowOverdraw: allowOverdraw,
    ),
  );
}
