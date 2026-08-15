# ADR-0026: UUID v7 as primary key from v1

Status: Accepted
Date: 2026-08-14

## Context

Syncing with Supabase is phase 6 and optional. But the choice of primary key is irreversible:
switching from autoincrement to UUID with real sales in the database requires rewriting every row
and every foreign key.

## Decision

Every syncable table uses `TEXT PRIMARY KEY` with a client-generated **UUID v7**, from the very
first migration.

`sync_outbox` and `print_queue` are excepted: they are local, ephemeral and never travel as
entities, so they may use autoincrement.

v7 is chosen over v4 because v7 is time-sortable, which preserves index locality and avoids the
fragmentation that inserting random keys into a B-tree produces.

## Alternatives considered

**Local autoincrement + a mapping table for remote ids.** Rejected: it forces id translation on
every sync operation and gives the same record two identities, which complicates debugging exactly
when clarity is most needed.

**UUID v4.** Rejected for its index cost. With tens of thousands of sales a year the difference is
measurable.

**Postponing the decision to phase 6.** Rejected: that is precisely the mistake that makes the
migration expensive.

## Consequences

### Positive
- Sync is idempotent by construction: retrying a push is a safe `upsert`.
- A record has the same identity locally and in the cloud.
- Ids can be generated without hitting the database, which simplifies building aggregates in
  memory.

### Negative and accepted costs
- 36-character keys instead of integers: more space and larger indexes. Irrelevant at this scale.
- `receipt_number` remains a separate integer sequence, because the shopkeeper needs a short number
  she can read out and search for.
