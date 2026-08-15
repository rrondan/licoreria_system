# ADR-0023: A single type for row and entity

Status: Accepted
Date: 2026-08-14

Supersedes ADR-0008.

## Context

The audit of the reference project found that the model/entity split was empty ceremony in at least
4 cases: pairs of classes with the same fields and no transformation at all, and a `toEntity()`
mapping spread across four different places, following the documented convention 1 time out of 21.

With drift the risk gets worse: drift already generates a row class per table. Defining a domain
entity on top would produce two identical classes and a mapping that contributes nothing.

## Decision

A single type per table, via `@UseRowClass` pointing at a Freezed class that lives in
`domain/entities/`. Drift does not generate a row class; it uses ours.

Explicit mapping is reserved for **aggregates**, where the domain type genuinely differs from the
rows: `Sale` with its lines and payments, `Cart` under construction.

Rules inherited from ADR-0008 that remain in force:

1. **Mandatory, uniform structural equality.** Every entity is `@freezed`. No exceptions, no
   hand-rolled `Equatable`, no plain classes, no hand-written `==`/`hashCode`. Structural equality
   is not optional because BLoC states depend on it (ADR-0002, rule 1).
2. **Anti-ceremony.** No intermediate type is created when there is nothing to contribute. A
   mapping is only written if it collapses columns, applies a value object (`Money`, `Barcode`,
   `Quantity`), enforces an invariant, or hides technical columns (`sync_state`, `updated_at`, the
   outbox `id`). If the resulting type would be identical to the row, **it does not exist**.
3. Entities **do not** contain Flutter or design-system types. A category color is stored as a
   `String`/`int` and resolved in `presentation/` (ADR-0001, rule 1).
4. In phase 6, Supabase DTOs will be a separate type in `data/`, never the domain entity.

**Plan B if `@UseRowClass` does not play well with Freezed:** use drift's generated classes directly
as domain types, exposed with a `typedef` in `domain/`. The coupling is accepted in exchange for not
reintroducing the ceremony. Rule 1 still holds: drift's generated classes already come with complete
structural equality.

## Alternatives considered

**Two types with explicit mapping always.** This is the "correct" answer per orthodox Clean
Architecture, and it is what ADR-0008 proposed. Rejected on evidence: in the reference project that
pattern produced duplication with no benefit in most cases, and the mapping convention was broken in
20 of 21 files.

**Using drift directly in `presentation/`.** Rejected: it removes any possibility of testing the
logic without a database.

## Consequences

### Positive
- An entire mapping layer and its tests disappear.
- Structural equality guaranteed by Freezed, which fixes the failure observed in the reference
  project: 12 of 17 entities without equality were breaking BLoC state deduplication.
- One single place to change a field.

### Negative and accepted costs
- `domain/` knows the column names, even though it does not import drift.
- Constructor names must line up with the columns; renaming a column forces touching the entity.
- The barrier that isolated the UI from a schema migration is lost, and that was ADR-0008's main
  argument. It is offset by the verified migrations of ADR-0025: the risk is attacked at the
  migration, not with a layer of indirection.
- Requires validating in a spike before committing to the schema.
