import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/table_mixins.dart';

/// Receipts waiting to be printed — ADR-0027.
///
/// The queue is what makes prohibition 10 enforceable: **a printing failure never
/// blocks a sale**. The sale is persisted in its transaction, the receipt is
/// enqueued, and if the printer is out of paper the row stays here — visible,
/// retryable, and with its error legible (BR-90, BR-91).
///
/// Local and ephemeral, so it takes the two exceptions of `01-data-model.md`:
/// autoincrement rather than a UUID, because these rows never travel as entities,
/// and `created_at` alone rather than the audit trio, because a printed receipt is
/// finished with. `status` and `attempts` already carry the state an `updated_at`
/// would duplicate.
class PrintQueueTable extends Table with EphemeralTable {
  @override
  String get tableName => 'print_queue';

  TextColumn get type => text()();

  /// Not a foreign key: the queue outlives nothing and is cleaned independently,
  /// and a receipt for a sale is identified by the payload it already carries.
  TextColumn get saleId => text().nullable()();

  /// Already-rendered ESC/POS bytes. Rendering happens once, at enqueue time, so a
  /// retry three hours later prints exactly what the first attempt would have —
  /// not what the catalog says now.
  BlobColumn get payload => blob()();

  TextColumn get status => text().withDefault(const Constant('pending'))();

  IntColumn get attempts => integer().withDefault(const Constant(0))();

  TextColumn get lastError => text().nullable()();

  @override
  List<String> get customConstraints => const [
    "CHECK (type IN ('sale_receipt', 'session_close', 'reprint'))",
    "CHECK (status IN ('pending', 'printed', 'failed'))",
  ];
}
