import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';

/// The catalog's only conversation with drift.
///
/// Extends [BaseLocalDataSource] so every failure goes through one mapping
/// (ADR-0009), and catches concrete types only — `on Exception catch` is forbidden
/// here by rule 5, which is the rule the reference project's single deviant
/// datasource broke while also abandoning the pattern entirely.
@lazySingleton
class CatalogLocalDataSource extends BaseLocalDataSource {
  const CatalogLocalDataSource(super.database);

  /// Live products with their live packagings.
  ///
  /// A single joined query rather than one watch per table: drift watches every
  /// table the query touches, so this re-emits on a change to either — which is
  /// what the screen needs, since a price change is a packaging change.
  ///
  /// `leftOuterJoin` rather than an inner join on purpose. A product with no
  /// packaging should not vanish from the catalog: INV-02 says it cannot exist, but
  /// its enforcing code is Phase 1, and a read path that silently hides broken data
  /// is how broken data survives.
  Stream<List<ProductWithPackagings>> watchCatalog() {
    final products = database.productsTable;
    final packagings = database.packagingsTable;

    final query =
        database.select(products).join([
            leftOuterJoin(
              packagings,
              packagings.productId.equalsExp(products.id) &
                  packagings.deletedAt.isNull(),
            ),
          ])
          ..where(products.deletedAt.isNull())
          ..orderBy([
            OrderingTerm(expression: products.name),
            OrderingTerm(expression: packagings.factor),
          ]);

    return query.watch().map(_group);
  }

  /// The product owning the packaging with this exact barcode.
  ///
  /// Soft-deleted packagings are excluded, which matters more than it looks: the
  /// partial unique index that enforces INV-04 also excludes them, so a deleted
  /// packaging releases its barcode and a query that still saw it would report a
  /// duplicate that the schema deliberately allows.
  Future<ProductWithPackagings?> findByBarcode(String barcode) {
    return guard(() async {
      final packagings = database.packagingsTable;

      final matches =
          await (database.select(packagings)
                ..where(
                  (row) =>
                      row.barcode.equals(barcode) & row.deletedAt.isNull(),
                ))
              .get();

      if (matches.isEmpty) return null;

      if (matches.length > 1) {
        // BR-04: a scan can never return two packagings, and when it does that is
        // a data error to report rather than resolve by picking the first. The
        // partial unique index makes this unreachable; it is checked anyway
        // because the rule says "must be reported" and an unreachable branch is
        // cheaper than the alternative reading of that sentence.
        throw AppErrorFactories.persistenceDuplicate(
          code: 'BR-04',
          context: 'findByBarcode',
        );
      }

      final packaging = matches.single;
      final product =
          await (database.select(database.productsTable)..where(
                (row) => row.id.equals(packaging.productId) &
                    row.deletedAt.isNull(),
              ))
              .getSingleOrNull();

      if (product == null) return null;

      final siblings =
          await (database.select(packagings)
                ..where(
                  (row) =>
                      row.productId.equals(product.id) & row.deletedAt.isNull(),
                )
                ..orderBy([(row) => OrderingTerm(expression: row.factor)]))
              .get();

      return ProductWithPackagings(product: product, packagings: siblings);
    }, context: 'findByBarcode');
  }

  /// Folds the joined rows into one aggregate per product.
  ///
  /// The order the query established is preserved by using an insertion-ordered map
  /// and appending: sorting again here would be a second source of truth for
  /// ordering, and the two would eventually disagree.
  List<ProductWithPackagings> _group(List<TypedResult> rows) {
    final byProduct = <String, (Product, List<Packaging>)>{};

    for (final row in rows) {
      final product = row.readTable(database.productsTable);
      final packaging = row.readTableOrNull(database.packagingsTable);

      final entry = byProduct.putIfAbsent(
        product.id,
        () => (product, <Packaging>[]),
      );
      if (packaging != null) entry.$2.add(packaging);
    }

    return [
      for (final entry in byProduct.values)
        ProductWithPackagings(product: entry.$1, packagings: entry.$2),
    ];
  }
}
