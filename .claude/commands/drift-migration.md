---
description: Runs a complete drift schema migration, with dump and test, skipping no steps
argument-hint: <description of the schema change>
---

You are going to apply this schema change: $ARGUMENTS

This is the **most dangerous operation in the project**. It is the only category where a mistake
destroys a real business's data and cannot be undone. The four steps are mandatory and in order.
Skipping the fourth is exactly how data gets lost.

## Step 0 — Prior checks

1. Read `docs/domain/01-data-model.md`. **That document is the source of truth for the schema.**
   If the change you are asking me for is not reflected there, stop: the document is updated first,
   the code second.
2. Read all of `lib/core/database/`: the table definitions, the current `schemaVersion` and the
   existing `MigrationStrategy`.
3. Check `drift_schemas/` to see which versions are already dumped.

**Stop and ask if the change involves any of these:**
- Dropping a column or a table that may hold data
- Changing the type of an existing column
- Adding a `NOT NULL` column with no default
- Changing a PK or an FK
- Renaming anything

For those cases I need to decide the data preservation strategy myself.

## Step 1 — Change the schema

- Modify the table classes in `lib/core/database/tables/`.
- Bump `schemaVersion` by exactly 1.
- Keep the conventions: `TEXT` PK with UUID v7, `created_at` / `updated_at` / `deleted_at`, enums as
  `TEXT` with `CHECK`, money and quantities as `INTEGER`.

## Step 2 — Write the migration step

Add the case to `MigrationStrategy` in `onUpgrade`. Rules:

- The step is **idempotent** and **scoped to a single version jump**. Never write a migration that
  jumps two versions.
- Never use `deleteTable` + `createTable` as a shortcut if the table may hold data.
- If data needs backfilling, do it inside the same migration, with explicit values.
- Do not touch previous migration steps. They already ran in production.

Verify that `beforeOpen` still takes the **automatic backup** of the `.sqlite` file to
`backups/pre-v{N}-{timestamp}.sqlite` before applying any `onUpgrade`. If it does not exist, create
it: it is the safety net for all of this.

## Step 3 — Dump the schema

Run drift's dump to generate the reference schema for the new version:

```bash
fvm dart run drift_dev schema dump lib/core/database/app_database.dart drift_schemas/
fvm dart run drift_dev schema generate drift_schemas/ test/core/database/generated/
```

The new version's file must end up versioned in git. If it does not appear, something failed and
you do not continue.

## Step 4 — The migration test (NOT OPTIONAL)

Add to `test/core/database/migration_test.dart` a test for the `v{N-1} → v{N}` jump that:

1. Creates a database at the previous version using the generated schema.
2. **Inserts representative data**, including edge cases: nulls where allowed, the `store` row, at
   least one sale with its lines and its payments.
3. Applies the migration.
4. Verifies the new schema is the expected one (`verifySelf`).
5. Verifies that **the inserted data is still there and correct** after migrating.

Point 5 is the one that matters. A test that only checks the shape of the schema proves nothing
about the safety of the data.

## Step 5 — Close out

1. `fvm dart run build_runner build --delete-conflicting-outputs`
2. `fvm flutter analyze`
3. `fvm flutter test` — **all** migration tests, not just the new one. The previous jumps must keep
   passing.
4. Update `docs/domain/01-data-model.md` if the change was not already reflected there.
5. If the change adds or modifies an invariant, update `docs/domain/04-invariants.md` in the same
   change, with its mechanism and its named test.

Report: previous and new version, what changed table by table, which data could be affected, and
explicit confirmation that the migration test verifies data preservation and not just the shape of
the schema.

Do not commit. I review first.
