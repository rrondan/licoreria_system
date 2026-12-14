# ADR-0025: Versioned migrations with a test and a prior backup

Status: Accepted
Date: 2026-08-14

## Context

This is the only point in the project where a mistake is irreversible and destroys a real
business's data, with tax implications.

The reference project had no schema versioning and no migrations. Its de facto strategy when the
format changed was `catch → []`: silently discard the data. Acceptable for a 10-item search
history; catastrophic for a liquor store's sales history.

## Decision

Every schema change runs four steps, without exception, via `/drift-migration`:

1. Modify the tables and bump `schemaVersion` by exactly 1.
2. Add the step to `MigrationStrategy`, scoped to a single jump and idempotent.
3. Dump the schema to `drift_schemas/` with `drift_dev schema dump` and version it in git.
4. **Add a migration test** that inserts representative data at the previous version, applies the
   migration, and verifies that **the data is still there and correct**.

In addition, `beforeOpen` copies the `.sqlite` file to `backups/pre-v{N}-{timestamp}.sqlite` before
applying any `onUpgrade`, retaining 10 copies.

*Note, 2026-12-14 (audit of PR #29, S1): the app refuses to open a database whose version is above its own, and
changes nothing in it. Drift runs no step in that case and then writes the lower number, so the next update would
repeat a migration on tables that already have it.*

## Alternatives considered

**Migrations without a test.** This is the norm and what most people do. Rejected: a test that only
verifies the shape of the schema proves nothing about the safety of the data, and the shape is
precisely what drift already guarantees.

**Recreate tables and repopulate.** Simple and fast in development. Rejected as incompatible with
production data.

## Consequences

### Positive
- A migration that loses data is caught in CI, not on the store's PC.
- The prior backup allows rolling back even if the test did not cover the case.
- The schema of every published version is documented in the repo.

### Negative and accepted costs
- Every schema change costs more time. That is the deliberate cost.
- The repository accumulates schema files and migration tests that only ever grow.
