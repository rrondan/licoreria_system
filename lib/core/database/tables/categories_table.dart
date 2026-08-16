import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/table_mixins.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';

/// Catalog groupings for the POS grid.
///
/// `@UseRowClass` points drift at the Freezed entity in `domain/entities/` rather
/// than having it generate a row class of its own (ADR-0023). `generateInsertable`
/// is what produces `category.toInsertable()`, and it is the exact path the root
/// `build.yaml` protects: with the wrong builder order that insertable maps no
/// columns at all, warns rather than fails, and blows up later as an
/// `InvalidDataException`. The round-trip test is what catches it.
@UseRowClass(Category, generateInsertable: true)
@TableIndex.sql('''
  CREATE UNIQUE INDEX idx_category_name
    ON categories(name)
    WHERE deleted_at IS NULL;
''')
class CategoriesTable extends Table with AuditedTable {
  @override
  String get tableName => 'categories';

  /// Unique among live categories, per `01-data-model.md`. A partial unique index
  /// rather than a check in Dart: uniqueness that excludes soft-deleted rows is
  /// exactly what a partial index is for, and the database is the only place that
  /// can enforce it without a race.
  TextColumn get name => text()();

  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}
