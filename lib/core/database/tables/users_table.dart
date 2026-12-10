import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/table_mixins.dart';

/// The people who sign in — ADR-0036, schema v3.
///
/// Two roles (BR-110): the shopkeeper as `admin` and her helper as `assistant`. Each
/// signs in with a 4-digit PIN (BR-111), and **the PIN is never stored**: only a
/// salted hash, with the salt beside it. `pin_hash` is self-describing —
/// `pbkdf2-sha256$<iterations>$<base64>` — so the cost can be raised later without
/// a migration and without invalidating the PINs already set.
///
/// The recovery pair is the administrator's one-time code (BR-116), hashed the same
/// way. **INV-25** is the pair of row `CHECK`s below: an assistant holds no recovery
/// code, and the hash and salt are set or cleared together.
///
/// **INV-24** — at least one active administrator — is a minimum cardinality over the
/// whole table, so it is the users datasource's job, not this file's.
///
/// No row class from `domain/`: the domain `User` deliberately does not carry the
/// hashes, so the datasource maps drift's generated row to it and the hashes never
/// leave `data/`. They also never travel to Supabase in Phase 6.
class UsersTable extends Table with AuditedTable {
  @override
  String get tableName => 'users';

  TextColumn get name => text()();

  TextColumn get role => text()();

  TextColumn get pinHash => text()();

  TextColumn get pinSalt => text()();

  TextColumn get recoveryHash => text().nullable()();

  TextColumn get recoverySalt => text().nullable()();

  /// Someone who leaves is deactivated, not deleted: their sales keep pointing at
  /// them, and the close report still has a name to print.
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  /// Wrong PINs in a row since the last right one — BR-117, schema v4. On the row
  /// rather than in memory, so restarting the app does not reset it.
  IntColumn get failedPinAttempts => integer().withDefault(const Constant(0))();

  /// Epoch ms before which no PIN is checked for this user — BR-117, schema v4.
  /// `null` when not waiting.
  IntColumn get pinLockedUntil => integer().nullable()();

  @override
  List<String> get customConstraints => const [
    "CHECK (role IN ('admin', 'assistant'))",
    // INV-25 — an assistant has no recovery code, and the pair moves together.
    "CHECK (role = 'admin' OR (recovery_hash IS NULL AND recovery_salt IS NULL))",
    'CHECK ((recovery_hash IS NULL) = (recovery_salt IS NULL))',
  ];
}
