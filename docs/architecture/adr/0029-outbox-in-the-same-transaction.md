# ADR-0029: The outbox is written in the same transaction; sync lives off the critical path

Status: Accepted
Date: 2026-08-14

## Context

Syncing with Supabase is phase 6, but its design constrains the schema and the shape of the
transactions from v1.

The critical guarantee is that no window exists where a sale is persisted and its outbox entry is
not, or vice versa. Any failure there produces silent divergence between local and cloud.

## Decision

1. The `sync_outbox` row is inserted **inside the same drift transaction** as the business
   operation.
2. An independent `SyncService` drains the outbox. It is not a decorating repository.
3. **Movements are synced, not balances.** `stock_movements` travels; `current_stock` does not.
   Remote stock is derived from the movements.
4. A sync failure **never** blocks or delays a sale, and its errors do not use the same UI channel
   as cash errors.
5. **`OutboxWriter` (`lib/core/database/outbox_writer.dart`) is the only code that writes to
   `sync_outbox`.** A datasource injects it and calls it inside its own transaction; it never
   inserts into the table itself. The payload is a map the writer encodes, and the time comes from
   the injected `Clock`. *Added 2026-12-10 (D11, PR #9 review S6)*: until then each of the cash,
   catalog and users datasources had its own copy, and the copies had already drifted apart.
   `/review-architecture` treats any other insert into `sync_outbox` as a finding.
6. **The `store` table writes no outbox row.** Its data stays on the store's PC for now, and whether
   it is synced is decided in Phase 6 (BR-121, decided 2026-12-12 with the first-run wizard). *Added
   2026-12-13 (PR #25 audit)*. If Phase 6 syncs it, the row stored by then has no entry in
   `sync_outbox`: the first sync has to send it whole.

## Alternatives considered

**A `SyncingRepository` wrapping the local one.** Elegant on the surface. Rejected because the
decorator would write the outbox outside the wrapped repository's transaction, which is exactly the
window we want to eliminate.

**Syncing balances instead of movements.** Simpler to implement. Rejected because it makes
convergence impossible if two devices ever write: two conflicting absolute balances cannot be
reconciled, two movement logs can.

**Postponing the outbox table to phase 6.** Rejected: creating the table with real data on top is
an unnecessary migration. The table exists, empty, from v1.

## Consequences

### Positive
- Guaranteed atomicity between business data and outbox.
- The design is immune to stock conflicts by construction.
- Phase 6 requires touching neither the domain nor the existing transactions.

### Negative and accepted costs
- Every syncable operation pays for one extra write, even while sync does not exist.
- The outbox grows indefinitely until its purge is implemented.
