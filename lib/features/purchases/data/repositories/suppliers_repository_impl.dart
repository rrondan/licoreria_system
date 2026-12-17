import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/repositories/base_repository.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/purchases/data/datasources/suppliers_local_data_source.dart';
import 'package:licoreria_system/features/purchases/domain/entities/supplier.dart';
import 'package:licoreria_system/features/purchases/domain/repositories/suppliers_repository.dart';

/// The suppliers behind their contract. A save is one datasource transaction;
/// this class wraps it in `Result` and re-propagates (ADR-0006).
@LazySingleton(as: SuppliersRepository)
class SuppliersRepositoryImpl extends BaseRepository
    implements SuppliersRepository {
  const SuppliersRepositoryImpl(this._dataSource);

  final SuppliersLocalDataSource _dataSource;

  @override
  Stream<List<Supplier>> watchSuppliers() =>
      distinctList(_dataSource.watchSuppliers());

  @override
  Future<Result<Supplier, AppError>> saveSupplier({
    required String? id,
    required String name,
    required String? ruc,
    required String? phone,
    required String? notes,
  }) => guard(
    () => _dataSource.saveSupplier(
      id: id,
      name: name,
      ruc: ruc,
      phone: phone,
      notes: notes,
    ),
  );
}
