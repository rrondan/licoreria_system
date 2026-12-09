# ADR-0024: The transactional boundary is the repository

Status: Accepted
Date: 2026-08-14

## Context

Recording a sale touches six tables: `sales`, `sale_lines`, `sale_payments`, `stock_movements`,
`cash_movements` and `sync_outbox`. Either all of them are written or none is. A sale with lines
but without a stock movement silently corrupts inventory.

Someone has to open the transaction, and we have to decide who.

## Decision

The **repository**. It exposes a single atomic business operation —
`recordSale(Cart) → Future<Result<Sale, AppError>>` — and opens the drift transaction internally.

The use case orchestrates and validates, but never knows about the database.

## Alternatives considered

**The use case opens the transaction.** It would allow composing several repositories in a single
transaction. Rejected because it forces `domain/` to know about drift, violating the pure-domain
rule that is the foundation of the whole architecture.

**An injectable `UnitOfWork` passed as a parameter.** It preserves domain purity and allows
composition. Rejected as disproportionately complex: this project has one process, one PC, and no
operation that needs to compose two distinct aggregates.

## Consequences

### Positive
- The domain stays pure and testable without a database.
- Atomicity is a property of the method, not something the caller has to remember.
- The outbox is written inside the same transaction with no extra effort (ADR-0029).

### Negative and accepted costs
- Two repositories cannot be composed in one transaction. If that is ever needed, a `UnitOfWork`
  will have to be introduced or the operation moved into a single repository.
- Repository methods are chunkier and oriented towards the use case rather than the table.
