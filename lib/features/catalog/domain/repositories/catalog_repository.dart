import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_returnable.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/stock_exit_type.dart';

/// The catalog's contract — ADR-0006.
///
/// Pure domain: entities, `Result`, `AppError` and Dart types. It mentions nothing
/// from `data/` and nothing from Flutter, which is what makes adding Supabase in
/// Phase 6 an addition in `data/` rather than a rewrite.
///
/// **Read and write, since Phase 1.** Phase 0 built only the read direction, as
/// the template for the rest of the project; this is the write half, together
/// with the invariants that only a write path can uphold — INV-02, INV-05,
/// INV-07, INV-08.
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
  Future<Result<ProductWithPackagings?, AppError>> findByBarcode(
    String barcode,
  );

  /// The returnable links stored for [productId]'s packagings, keyed by
  /// packaging id — BR-31.
  ///
  /// One-shot, like [findByBarcode], because its only reader is the product
  /// form, which loads them **once** into a draft that must not be clobbered
  /// while she edits it. And it has a failure worth reporting: a form that
  /// could not load the links must not open, because saving it would replace
  /// them with nothing.
  Future<Result<Map<String, List<PackagingReturnable>>, AppError>>
  findReturnableLinks(String productId);

  /// The packagings that link [returnableProductId] as a returnable, grouped
  /// under their products — only the linking packagings, not all of them.
  ///
  /// What the product form shows before un-flagging a returnable, because
  /// saving that un-flag removes every one of those links (D6.1, decided
  /// 2026-12-09; see [saveProduct]). One-shot: it is asked once, at the moment
  /// of the decision.
  Future<Result<List<ProductWithPackagings>, AppError>> findPackagingsLinkingTo(
    String returnableProductId,
  );

  /// Creates or updates [product] together with [packagings] and the returnable
  /// links each packaging implies, all in **one transaction** (ADR-0024) — the
  /// mechanism behind INV-02.
  ///
  /// [isNew] selects insert vs. update for the product row. Every packaging
  /// whose `id` is not already in the database is inserted; the rest are
  /// updated in place — **editing a packaging never alters history** (BR-06),
  /// which is exactly why sale lines snapshot instead of joining. No packaging
  /// is ever removed by this call: the product form deactivates one by saving
  /// it here with its active flag off (ADR-0042), and Phase 1 exposes no delete
  /// for either products or packagings (2026-08-16 decision — irreversible
  /// deletion has no UI in this phase).
  ///
  /// [returnableLinksByPackagingId] gives, for each packaging's `id`, the
  /// complete set of returnable links it should have after this call — existing
  /// links for that packaging not present in the new set are removed, which is
  /// safe because a link carries no history of its own (unlike a packaging,
  /// which sale lines reference).
  ///
  /// The write is also the outbox's first producer (ADR-0029 rule 1): the
  /// product's and every touched packaging's row is mirrored into
  /// `sync_outbox` inside the same transaction.
  ///
  /// **INV-01 (exactly one default), INV-02 (a factor-1 packaging), INV-05
  /// (`chilledSurcharge` only if chillable) and INV-07 (a returnable's
  /// factor-1 packaging has a price)** are validated by `SaveProductUseCase`
  /// before this method is ever called — it has [product] and [packagings]
  /// together in memory, same as this method, and ADR-0004 rule 2 puts
  /// business validation in the use case. What stays here is what a use case
  /// cannot check without a live query: **INV-08's first clause**, that each
  /// `returnableProductId` actually points at a product with
  /// `isReturnable = true`.
  ///
  /// The same clause from the other side: updating a product to
  /// `isReturnable = false` **removes every link pointing at it**, in the same
  /// transaction (D6.1, decided 2026-12-09). Callers confirm that with the
  /// shopkeeper first, using [findPackagingsLinkingTo].
  Future<Result<ProductWithPackagings, AppError>> saveProduct({
    required Product product,
    required bool isNew,
    required List<Packaging> packagings,
    required Map<String, List<PackagingReturnable>>
    returnableLinksByPackagingId,
  });

  /// BR-65: records the count of [productId], leaving its stock at
  /// [countedUnits], in one transaction (ADR-0024). Answers the difference
  /// recorded, `0` when there was none and nothing was written.
  Future<Result<int, AppError>> recordStocktake(
    String productId,
    int countedUnits,
  );

  /// BR-62: records that [units] of [productId] left without a sale, and why,
  /// in one transaction (ADR-0024). The movement keeps the product's average
  /// cost of that moment, which none of the three types changes (BR-61).
  ///
  /// [amount], in céntimos, is what was paid in cash for an external
  /// withdrawal, or `null` for nothing (BR-63). It enters the open session in
  /// the same transaction, so without one of today's business day the whole
  /// exit is refused (BR-20, BR-76). With another type it is not recorded.
  ///
  /// Answers the product's stock after the exit. It may be negative (BR-23).
  Future<Result<int, AppError>> recordStockExit({
    required String productId,
    required StockExitType type,
    required int units,
    required String reason,
    required int? amount,
    required String userId,
  });

  /// Toggles `products.is_active`. Reversible from the same screen — the
  /// shopkeeper's own decision (2026-08-16): deactivating hides the product
  /// from the POS grid and keeps its history, activating undoes exactly that.
  /// Nothing is promoted here, unlike [setPackagingActive]: there is no
  /// "default among products" for a hidden product to leave behind.
  Future<Result<void, AppError>> setProductActive(
    String productId, {
    required bool isActive,
  });

  /// Toggles `packagings.is_active`. If [isActive] is `false` and the
  /// packaging being deactivated was the product's default, promotes another
  /// active packaging of the same product to default in the same transaction —
  /// INV-01's "at least one" half, which only a write path can uphold.
  Future<Result<void, AppError>> setPackagingActive(
    String packagingId, {
    required bool isActive,
  });

  /// Every live category, ordered by `sort_order` — the read half of category
  /// management. Deduplicated the same way [watchCatalog] is (ADR-0033).
  Stream<List<Category>> watchCategories();

  /// Creates a category. Phase 1 scope is create, rename and reorder — no
  /// delete: `categories` is catalog structure, not store data, and no use
  /// case for removing one has appeared yet (2026-08-16 decision, noted in
  /// `docs/plan/status.md`).
  Future<Result<Category, AppError>> createCategory(Category category);

  /// Renames a category. Every product referencing it keeps its `categoryId`
  /// unchanged; nothing snapshots a category name, so a rename is visible in
  /// every report immediately, past ones included.
  Future<Result<void, AppError>> renameCategory(String id, String name);

  /// Reassigns `sort_order` to match [orderedIds]'s position, in one
  /// transaction — the POS grid order is a single ordering, not a per-category
  /// value the caller computes.
  Future<Result<void, AppError>> reorderCategories(List<String> orderedIds);
}
