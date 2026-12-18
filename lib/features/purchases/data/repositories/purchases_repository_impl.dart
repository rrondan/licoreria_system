import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/repositories/base_repository.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/purchases/data/datasources/purchases_local_data_source.dart';
import 'package:licoreria_system/features/purchases/domain/entities/handed_returnable.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_product.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_document_type.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_line.dart';
import 'package:licoreria_system/features/purchases/domain/entities/recorded_purchase.dart';
import 'package:licoreria_system/features/purchases/domain/repositories/purchases_repository.dart';

/// The purchase's boundary — ADR-0024: one datasource call is one
/// transaction. It re-propagates what the datasource raises, unclassified.
@LazySingleton(as: PurchasesRepository)
class PurchasesRepositoryImpl extends BaseRepository
    implements PurchasesRepository {
  const PurchasesRepositoryImpl(this._dataSource);

  final PurchasesLocalDataSource _dataSource;

  @override
  Stream<List<PurchasableProduct>> watchPurchasableProducts() =>
      distinctList(_dataSource.watchPurchasableProducts());

  @override
  Future<Result<RecordedPurchase, AppError>> recordPurchase({
    required List<PurchaseLine> lines,
    required PurchaseDocumentType documentType,
    required String? documentNumber,
    required String userId,
    required String? authorizedByUserId,
    required String? supplierId,
    required List<HandedReturnable> handedReturnables,
  }) => guard(
    () => _dataSource.recordPurchase(
      lines: lines,
      documentType: documentType,
      documentNumber: documentNumber,
      userId: userId,
      authorizedByUserId: authorizedByUserId,
      supplierId: supplierId,
      handedReturnables: handedReturnables,
    ),
  );
}
