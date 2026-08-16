import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';

/// The catalog's contract — ADR-0006.
///
/// Pure domain: entities, `Result`, `AppError` and Dart types. It mentions nothing
/// from `data/` and nothing from Flutter, which is what makes adding Supabase in
/// Phase 6 an addition in `data/` rather than a rewrite.
///
/// **Read only.** Creating, editing and soft-deleting products and packagings is
/// Phase 1, whole, together with the invariants that only a write path can uphold —
/// INV-02, INV-05, INV-07, INV-08. Phase 0 builds the read direction so that the
/// slice exists end to end and can be copied; a product form appearing here would
/// mean the cut had broken.
///
/// Note the two shapes and the fact that they do not mix (ADR-0022):
///
/// - **Live reads → `Stream<T>`.** The UI updates itself, there are no reload
///   events, and the stream is already deduplicated when it arrives (ADR-0033).
/// - **Everything else → `Future<Result<T, AppError>>`.**
///
/// `Stream<Result<T, AppError>>` does not exist.
abstract class CatalogRepository {
  /// Every live product with its live packagings, ordered by name.
  ///
  /// Re-emits when the data changes, and **only** when it changes: drift's `watch`
  /// fires on every write to either table, so the repository deduplicates before the
  /// stream crosses into the domain.
  ///
  /// Soft-deleted rows are excluded. No business query reads a row with a non-null
  /// `deletedAt`.
  Stream<List<ProductWithPackagings>> watchCatalog();

  /// The product owning the packaging with this exact barcode, or `null`.
  ///
  /// A `Future<Result<…>>` rather than a stream because it is a one-shot lookup with
  /// a failure worth reporting: **BR-04 says one barcode identifies exactly one
  /// packaging, and finding two is a data error that must be reported, not resolved
  /// by picking the first.** That is the error channel this signature exists for.
  ///
  /// Name search is not here. It is a **local filter over the in-memory catalog**
  /// (BR-08) applied to the stream above — with 50 to 70 products the whole catalog
  /// fits in memory, and a round trip per keystroke would be slower and no more
  /// correct.
  Future<Result<ProductWithPackagings?, AppError>> findByBarcode(String barcode);
}
