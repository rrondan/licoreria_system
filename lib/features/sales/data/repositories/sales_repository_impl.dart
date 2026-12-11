import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/repositories/base_repository.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/sales/data/datasources/sales_local_data_source.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/recorded_sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/entities/sellable_packaging.dart';
import 'package:licoreria_system/features/sales/domain/entities/selling_status.dart';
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
  Future<Result<RecordedSale, AppError>> recordSale({
    required Cart cart,
    required List<SalePayment> payments,
    required String userId,
  }) => guard(
    () =>
        _dataSource.recordSale(cart: cart, payments: payments, userId: userId),
  );
}
