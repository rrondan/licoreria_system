# ADR-0022: Separate reactive reads from transactional commands

Status: Accepted
Date: 2026-08-14

## Context

The main reason for choosing drift over the alternatives is `watch`: queries that emit a `Stream`
and re-emit on their own when the underlying data changes. In a POS that matters a lot: a sale must
update on-screen stock, the day's cash count and the NRUS threshold accumulation without anyone
triggering a reload.

The reference project did not have a single `Stream` in `lib/`: every read was a `Future` with
explicit reload events. That pattern, carried over as-is, would waste drift and fill the BLoCs with
`reloadX` events.

## Decision

Repositories expose two kinds of operation, and they do not mix:

- **Live UI reads** → `Stream<T>`, built with drift's `watch`.
- **Commands** → `Future<Result<T, AppError>>`.

`Stream<Result<T, AppError>>` does not exist.

## Alternatives considered

**Everything with `Future` + reload events.** This is what the reference project did. Rejected
because it forces every screen to know which other operations invalidate its data — coupling that
grows quadratically.

**Everything with `Stream`, commands included.** Rejected because a command has a single result;
modelling it as a stream muddles the intent and complicates error handling.

**`Stream<Result<T,E>>` for reads.** Rejected because a failure reading from local SQLite is a
programming bug, not an expected domain error. Wrapping it in `Result` forces the UI to handle a
branch that in practice never happens, and pollutes the type.

## Consequences

### Positive
- The UI stays consistent on its own. Zero reload events.
- Stock, the cash count and the NRUS status indicator are correct by construction.
- Error handling is concentrated where it genuinely occurs: on writes.

### Negative and accepted costs
- A SQLite error on a read propagates as an exception and reaches the global guarded zone, not a
  screen error state. That is acceptable: it means there is a bug, and we want to see it, not
  swallow it.
- Read tests use `emitsInOrder` instead of simple assertions.
