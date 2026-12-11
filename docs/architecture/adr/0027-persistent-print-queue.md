# ADR-0027: Decoupled printing through a persistent queue

Status: Accepted
Date: 2026-08-14

## Context

The printer can fail for physical and frequent reasons: out of paper, cover open, loose cable,
switched off. If printing is part of the sale transaction, any of those prevents taking payment.

This is a business decision before a technical one: which is worse, a sale without a receipt or a
lost sale?

## Decision

Printing **never** blocks a sale. The order is:

1. Validate
2. Sale transaction (persists everything)
3. Confirm to the shopkeeper
4. Render the receipt to bytes and enqueue it in `print_queue`
5. A worker drains the queue with retries

The queue is visible to the shopkeeper and retryable by hand. Any receipt can be reprinted from the
sales history.

### Amendment 2026-12-11 — a voided sale prints nothing, and a late receipt keeps the drawer shut

Two decisions of the developer while answering the PR #12 review narrow the paragraphs above:

- "Any receipt" means any receipt of a **completed** sale. A voided sale is not reprinted, and its
  receipt leaves the queue if it was still waiting (BR-24). Every read of the queue leaves it out by
  looking at the sale, so the void's transaction does not need to know about printing.
- The stored bytes are what prints, however many retries it takes, **except for the drawer pulse**:
  only the first attempt carries it (BR-94).

## Alternatives considered

**Synchronous printing inside the transaction.** It guarantees that every recorded sale has a
receipt. Rejected: it turns a paper problem into a lost sale, and at a counter with a queue of
customers that is unacceptable.

**Synchronous printing outside the transaction, with in-memory retry.** Simpler. Rejected because
closing the app loses the pending receipts.

## Consequences

### Positive
- The store can operate with no printer (BR-90), which also makes development easier.
- Pending receipts survive an application restart.
- Rendering to bytes is testable without hardware.

### Negative and accepted costs
- A paid sale may exist whose receipt was never printed. Mitigated by making the queue visible and
  persistent.
- The shopkeeper may hand over the change before the paper comes out. That is exactly what happens
  today without a system.
- One more worker to maintain, with its own error state.
