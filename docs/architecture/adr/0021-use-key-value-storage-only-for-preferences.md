# ADR-0021: Use key-value storage only for preferences, never for domain data

Status: Accepted
Date: 2026-08-12

## Context

The POS needs to store two very different classes of thing:

1. **Business data**: products, prices, sales, sale lines, stock, cash movements. Structured,
   related, queryable, and whose loss is unacceptable.
2. **Installation preferences**: selected printer, window size, last open section, log level, store
   details for the receipt.

The reference project **does not distinguish** between them: `shared_preferences` is its only
persistence, and for structured data it uses a very specific anti-pattern — a complete JSON array
inside a single string, rewritten in full on every save, **with no model, no schema, no version and
no migration**. Its only resilience to a format change is two `catch → []` blocks that **silently
delete all the content**.

For a 10-item search history that is acceptable. For a liquor store's sales history it would be the
destruction of the business's data.

## Decision

Strict separation by data type:

| Data type | Store |
|---|---|
| Products, prices, sales, lines, stock, cash, movements, outbox | **SQLite via drift** (source of truth) |
| Selected printer, window size/position, last section, log level, receipt details | **`shared_preferences`** |
| Supabase keys (phase 6) | **`--dart-define`** at build time (ADR-0014, rule 4) |

Rules:

1. **Forbidden to store domain data in `shared_preferences`**, and in particular forbidden the
   anti-pattern of a JSON blob of a collection inside a string.
2. **Forbidden `catch → []`** (or any variant that discards data silently) as persistence error
   handling. Every read failure propagates as `AppError.persistence` (ADR-0004) and is logged
   (ADR-0020). Corrupted data must **never** be indistinguishable from "no data".
3. Preference access is encapsulated in a class with **per-key typed accessors**, like the reference
   project's preferences datasource. **Without** the generic passthroughs (`setString(key, value)`
   with an arbitrary key) that it adds and that nullify the typed API.
4. Every drift table has a versioned schema and an explicit, tested migration (ADR-0025; ADR-0017
   rule 7).
5. **No secret or credential in `shared_preferences`**: it is not encrypted. If a cashier PIN is ever
   needed, a **hash** is stored, never the value.
6. Preferences are **expendable by definition**: the app must start with defaults if the file is lost
   or corrupted. Domain data is not expendable, which is why it goes to the database with an
   automatic backup taken before every migration (ADR-0025).

## Alternatives considered

**Using `shared_preferences` for everything, like the reference project.**
Rejected categorically. It has no queries (you would have to load every sale into memory to total a
day), no transactions (a sale touching 4 collections cannot be atomic), no referential integrity, no
indexes, and its write pattern is rewriting the whole blob — which with thousands of sales is
unviable and, on a power cut mid-write, leaves the file corrupted. That project already shows the
failure mode: the `catch → []` that erases the history on any change of shape.

**Using drift for preferences too**, with a key-value table, and dropping `shared_preferences`.
Rejected, although it is the most coherent alternative and the most defensible of the three. In
favor: one store, one mental model, transactions for everything. Against, and decisive: preferences
are needed **before** the database is available (to decide where the database file is, and to be able
to show an error if the database does not open), and putting them in the database creates a circular
dependency at startup. Besides, preferences are expendable (rule 6) while domain data is not, and
mixing them subjects the trivial to the same migration regime as the critical.

**Custom configuration files** (JSON or INI in the app directory) instead of `shared_preferences`.
Rejected for adding nothing over `shared_preferences` on Windows — which is internally a file
already — and for reintroducing parsing, atomic writing and corruption handling by hand. It would be
going straight back to the JSON blob anti-pattern, but outside a proven library. Its only point in
favor (that a human could edit the file to configure the installation) is better solved with a
settings screen in the app.

## Consequences

### Positive

- Business data gets transactions, queries, indexes and integrity: a sale is recorded atomically or
  not at all (enables ADR-0009 rule 2 and ADR-0024).
- It eliminates by construction the most destructive failure mode observed: silent deletion on a
  format change.
- Preferences stay simple and available at startup, with no dependency on the database.
- Rule 3 keeps preference access typed and auditable: you know exactly which keys exist.
- Rule 6 clarifies the backup regime: only the database needs backup and migration.

### Negative and accepted costs

- **Two stores**: you have to decide in each case where a piece of data goes, and there are edge
  cases (are the store details for the receipt an installation preference or domain data? They are
  resolved as a preference, but it is arguable).
- drift adds weight, codegen (ADR-0016) and a considerably steeper learning curve than
  `shared_preferences`.
- Rule 2 forces genuinely handling persistence errors in the UI rather than hiding them: more work,
  and error states that have to be designed.
- Rule 4 (versioned, tested migrations) is a permanent cost on every schema change, and it is the
  work the reference project never had to do.
- `shared_preferences` is not encrypted: rule 5 is a convention and depends on discipline. The
  reference project breaks it.
- A database file on the client's PC is a physical asset somebody has to back up; with no backup
  policy, this decision concentrates all the risk in a single file.

## Empirical evidence

From the audited codebase:

**The shape of preference access, which is kept**
- A `@lazySingleton` that is the **sole** owner of the `SharedPreferences` instance, injected via the
  constructor, with keys declared as private `static const` in a single place: the explicit catalog
  rule 3 requires.
- Per-key typed accessors (`save`/`get`/`has`/`remove`) and grouped cleanup operations.
- Returns using Dart 3 *records* to group related values: an elegant pattern that is kept.
- Resolution with `@preResolve` before `runApp`, exactly the pattern the drift database will use.
- It is also **one of the few infrastructure components with its own test** there.

**The anti-pattern that is forbidden, and its failure mode**
- **Two domain collections stored as a JSON string**, with the full read-modify-write cycle on every
  write: read the whole blob, decode, deduplicate, insert at the front, trim to 10 and rewrite
  entirely. The items are `Map<String,dynamic>` with no model, no `@freezed` and no `fromJson` —
  unlike everything that came from the network.
- **`catch → []` that deletes silently** in 4 places (two datasources and their two repositories).
  Motivates rule 2. It is the codebase's most destructive failure: a format change is equivalent to a
  deletion.
- **No version and no migration** anywhere in the persistence path (verified): there is no version
  key and no migration routine. Motivates rule 4.
- **9 untyped generic passthroughs** with caller-supplied arbitrary keys: a back door that completely
  nullifies the typed API in the same file. Motivates rule 3.
- **A credential persisted in plain text** in an unencrypted store, with no secure-storage dependency
  in the project. Motivates rule 5.
- A bug caused directly by the schemaless format: a field read under a different name from the one
  that was never persisted, and therefore always empty. It is exactly the defect a schema with
  migrations would have made impossible.
- **Total absence of an embedded database** verified against the manifest and the lockfile: no
  sqflite, drift, hive, isar, objectbox, sembast or realm. All persistence was key-value, and no
  datasource did file I/O.
