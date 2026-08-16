import 'package:uuid/uuid.dart';

/// Primary keys for every syncable table — ADR-0026.
///
/// **UUID v7, generated on the client, from the very first migration.** The choice
/// of primary key is the one decision in the schema that cannot be walked back:
/// switching from autoincrement to UUID with real sales in the database means
/// rewriting every row and every foreign key. So it is taken now, before there is
/// anything to rewrite, even though sync is Phase 6 and optional.
///
/// v7 over v4 because v7 is time-sortable. Inserting random keys into a B-tree
/// fragments it; v7 keys arrive in roughly increasing order and preserve index
/// locality. With tens of thousands of sales a year the difference is measurable.
///
/// Two tables are exempt and use autoincrement instead: `sync_outbox` and
/// `print_queue`. They are local, ephemeral, and never travel as entities.
abstract final class IdGenerator {
  static const Uuid _uuid = Uuid();

  /// A fresh UUID v7. Callable without touching the database, which is what makes
  /// building an aggregate in memory before persisting it possible.
  static String newId() => _uuid.v7();
}
