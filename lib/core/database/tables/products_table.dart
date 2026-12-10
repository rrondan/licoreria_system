import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/table_mixins.dart';
import 'package:licoreria_system/core/database/tables/categories_table.dart';
import 'package:licoreria_system/core/database/tables/users_table.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product.dart';

/// The inventory unit. **Stock is always carried in base units**, never in packs.
///
/// Two invariants are enforced here as row `CHECK`s, which is the mechanism
/// `04-invariants.md` declares for both:
///
/// - **INV-06** — a returnable is never chillable. A bottle with a deposit is not
///   sold cold; the combination would be a data error with a price attached.
/// - **INV-20** — average cost is never negative. The weighted-average formula does
///   not apply when previous stock is zero or below, and BR-61 says the new cost is
///   simply the purchase cost. The `CHECK` is what makes a mistake in that branch
///   fail loudly instead of quietly poisoning every margin report afterwards.
@UseRowClass(Product, generateInsertable: true)
class ProductsTable extends Table with AuditedTable {
  @override
  String get tableName => 'products';

  TextColumn get name => text()();

  TextColumn get categoryId =>
      text().references(CategoriesTable, #id)();

  /// Derived cache of the movements (BR-60). Signed: negative stock means goods
  /// left unrecorded, and it is shown highlighted rather than clamped (BR-23).
  IntColumn get currentStock => integer().withDefault(const Constant(0))();

  IntColumn get reorderLevel => integer().withDefault(const Constant(0))();

  /// Céntimos per base unit, weighted average (BR-61).
  IntColumn get averageCost => integer().withDefault(const Constant(0))();

  BoolColumn get isReturnable => boolean().withDefault(const Constant(false))();

  BoolColumn get isChillable => boolean().withDefault(const Constant(false))();

  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  /// Created by the assistant mid-sale and not yet reviewed by the administrator
  /// (BR-114). Added in v3.
  BoolColumn get pendingReview =>
      boolean().withDefault(const Constant(false))();

  /// Null for every product that predates users (v3), and for seeded ones.
  TextColumn get createdByUserId =>
      text().nullable().references(UsersTable, #id)();

  @override
  List<String> get customConstraints => const [
    // INV-06 — a returnable product is not chillable.
    'CHECK (NOT (is_returnable = 1 AND is_chillable = 1))',
    // INV-20 — average cost is never negative.
    'CHECK (average_cost >= 0)',
  ];
}
