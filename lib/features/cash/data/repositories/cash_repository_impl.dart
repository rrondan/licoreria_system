import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/repositories/base_repository.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/cash/data/datasources/cash_local_data_source.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_session.dart';
import 'package:licoreria_system/features/cash/domain/entities/open_cash_session.dart';
import 'package:licoreria_system/features/cash/domain/repositories/cash_repository.dart';

/// The cash session behind its contract. Each command is one datasource
/// transaction; this class wraps it in `Result` and re-propagates (ADR-0006).
@LazySingleton(as: CashRepository)
class CashRepositoryImpl extends BaseRepository implements CashRepository {
  const CashRepositoryImpl(this._dataSource);

  final CashLocalDataSource _dataSource;

  /// Deduplicated (ADR-0033): the trigger query re-runs on every write to four
  /// tables, most of which change nothing the cash screen shows.
  @override
  Stream<OpenCashSession?> watchOpenSession() =>
      _dataSource.watchOpenSession().distinct();

  @override
  Stream<bool> watchHasClosedSession() =>
      _dataSource.watchHasClosedSession().distinct();

  @override
  Future<Result<CashSession, AppError>> openSession({
    required int openingFloat,
    required String userId,
  }) => guard(
    () => _dataSource.openSession(openingFloat: openingFloat, userId: userId),
  );

  @override
  Future<Result<CashMovement, AppError>> recordMovement({
    required CashMovementType type,
    required int amount,
    required String reason,
    required String userId,
    required bool allowOverdraw,
  }) => guard(
    () => _dataSource.recordMovement(
      type: type,
      amount: amount,
      reason: reason,
      userId: userId,
      allowOverdraw: allowOverdraw,
    ),
  );

  @override
  Future<Result<CashSession, AppError>> closeSession({
    required int countedAmount,
    required String? notes,
    required String userId,
    required Boleta? consolidatedBoleta,
  }) => guard(
    () => _dataSource.closeSession(
      countedAmount: countedAmount,
      notes: notes,
      userId: userId,
      consolidatedBoleta: consolidatedBoleta,
    ),
  );
}
