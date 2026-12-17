import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/purchases/domain/entities/supplier.dart';

/// The suppliers a purchase may name — BR-127.
abstract interface class SuppliersRepository {
  /// Every supplier not deleted, alphabetically ignoring case and accents.
  /// Re-emits when one is registered, edited or deleted.
  Stream<List<Supplier>> watchSuppliers();

  /// Registers a supplier, or edits [id], with its outbox row (ADR-0029).
  ///
  /// Refused with code `BR-127` when another supplier not deleted has the same
  /// name, ignoring case, accents and the spaces around it, or the same RUC;
  /// checked inside the transaction, and nothing is written then.
  Future<Result<Supplier, AppError>> saveSupplier({
    required String? id,
    required String name,
    required String? ruc,
    required String? phone,
    required String? notes,
  });
}
