# ADR-0030: Business day with a configurable cutoff hour

Status: Accepted
Date: 2026-08-14

## Context

The store sometimes trades until 1 a.m. If reports group by calendar date, sales after midnight
fall into the next day: the cash session close does not match what the shopkeeper counts,
Saturday's report shows up split, and the monthly NRUS threshold accumulation shifts at the month
boundary.

## Decision

Every report, the cash session close, the consolidation of undocumented sales and the NRUS
threshold calculation group by **business day**:

```
businessDay(timestamp) = localDate(timestamp − cutoffHour)
```

`store.cutoff_hour` is stored as minutes since midnight, default `300` (05:00), and is chosen in the
first-run wizard.

Any query that groups by the raw date is a defect.

## Alternatives considered

**Grouping by calendar date.** The simplest option. Rejected because it produces reports that do
not match the reality of the business, which is the only criterion that matters.

**Grouping by cash session.** Attractive: the session already delimits a trading day. Rejected
because the shopkeeper could forget to close the session, or close twice in one day, and then the
monthly reports would be at the mercy of her operational discipline.

**A fixed cutoff hour at 06:00.** Rejected because making it configurable costs almost nothing and
the store's hours may change.

## Consequences

### Positive
- Reports match the shopkeeper's sense of what she sold "yesterday".
- The cash session close matches what is physically in the drawer.
- The NRUS threshold status indicator does not shift at month boundaries.

### Negative and accepted costs
- Every report query carries the cutoff subtraction. It is easy to forget, which is why it is in
  `CLAUDE.md` and in the glossary as a term of its own.
- Changing the cutoff hour with existing history regroups past reports. That is acceptable because
  it is an initial configuration decision, not a daily operational one.
