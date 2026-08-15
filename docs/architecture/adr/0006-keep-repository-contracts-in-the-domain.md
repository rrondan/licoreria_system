# ADR-0006: Keep repository contracts in the domain and implementations in data

Status: Accepted
Date: 2026-08-12

## Context

The project starts 100% offline with SQLite/drift as the source of truth, and in a later phase will
add optional syncing to Supabase with an outbox pattern. In other words: **we know in advance that
the data source is going to change shape**, even though the business will not.

We need that future change not to force rewriting the domain or the UI. It is the main reason it is
worth paying the ceremony of Clean Architecture (ADR-0001) in a single-developer project.

The reference project applies the pattern across 10 repositories and follows it well in 8 of them,
but shows two concrete ways of breaking it, both instructive.

## Decision

For every domain aggregate there is an **abstract interface** in
`features/<slice>/domain/repositories/` and an implementation in
`features/<slice>/data/repositories/`, registered against the interface.

1. The interface mentions **domain types only**: entities, value objects, `Result`, `AppError`, and
   Dart types. It is **forbidden** for it to mention classes declared in `data/` (Supabase DTOs) or
   in Flutter.
2. Every command returns `Result<T, AppError>` (ADR-0003). **No** repository command is left without
   an error channel. Reactive reads return `Stream<T>` (ADR-0022).
3. Registered with `@LazySingleton(as: MyRepository)`: consumers depend on the abstraction.
4. The implementation **does not reclassify errors**: `on AppError catch (e) => Error(e)`, plus a
   final `catch (e, st)` wrapping in `AppError.unknown`. Classification belongs to the datasource
   (ADR-0009).
5. If a shared type (a pagination wrapper, a composite result) is needed in a signature, it is
   declared in `domain/`, never in the implementation.
6. Use cases and BLoCs depend **only** on the interface.

For phase 6, the way to add Supabase is one of two, to be decided then: a second implementation of
the same interface, or a `SyncingXRepository` decorating the local implementation and writing to the
outbox. **Both possibilities only exist if this decision is respected from the start.** ADR-0029
fixes that the outbox is written in the same transaction, which tips the balance towards the second
option.

## Alternatives considered

**No interface: the BLoC/use case uses the concrete implementation directly.**
Rejected because it makes the project's stated goal impossible. Adding Supabase in phase 6 would
require editing every consumer, and testing a use case would require a real database. It is the
cheapest alternative today and the most expensive at exactly the moment the project grows — which is
a planned moment, not a hypothetical one.

**A single generic `Repository<T>` interface with CRUD** (`getAll`, `getById`, `save`, `delete`).
Rejected because POS operations are not CRUD: "record a sale" touches sales, lines, stock and cash
movements in one transaction; "close the session" computes and freezes. Forcing that into `save(T)`
pushes business logic out of the repository, into the use case or the BLoC, which then need to know
the schema. The repository must expose **atomic business operations**, not rows (see ADR-0024).

**The interface in `data/`, next to the implementation.**
Rejected because it inverts the direction of the dependency: the domain would have to import `data/`
to know its own contract, and the stable layer would come to depend on the volatile one. The
reference project has exactly this bug — from a misplaced type, not from a decision — and it serves
as a warning: a domain contract imports its own implementation just to obtain a pagination wrapper
declared there. A placement detail dragged 4 domain files into depending on the data layer.

## Consequences

### Positive

- Adding Supabase in phase 6 touches neither `domain/` nor `presentation/`: it is the concrete
  return on ADR-0001's investment.
- Use cases are tested with a repository mock, without SQLite: fast, deterministic tests.
- The domain remains the only description of the business, readable without knowing drift.
- It allows the decorator pattern for the outbox without the domain knowing sync exists.

### Negative and accepted costs

- One more file per aggregate, and every new signature is written twice (interface +
  implementation). With one developer that is real, daily friction.
- The abstraction can leak the detail anyway: if the interface returns types shaped like drift rows,
  you pay the cost without the benefit. Rule 1 is the one to watch, and it is precisely the one the
  reference project broke.
- Risk of anemic single-method interfaces that only forward to the DAO, adding indirection with no
  value. Acceptable when the aggregate really is simple; not acceptable as the default pattern.
- With drift, part of what a repository would do (typed queries, reactivity) already comes from the
  generated DAO. What belongs to the DAO and what to the repository must be decided explicitly so as
  not to create two layers doing the same thing. ADR-0024 resolves it: the transactional boundary is
  the repository.

## Empirical evidence

From the audited codebase, across 10 repositories:

**The pattern, correct in 8 of 10**
- Interfaces mentioning only domain types and returning `Future<Result<T, AppError>>`, with
  implementations that merely re-propagate (`on AppError catch (e) => Error(e)`).
- Registration against the interface, applied uniformly.
- **Rule 4 measured at 100% compliance**: zero constructions of `AppError.network`/`server` and zero
  catches of transport-library exceptions across the 10 repositories. Classification stayed where it
  belonged. It is the proof that the rule is sustainable when a canonical place exists (ADR-0009).

**What motivates rules 1, 2 and 5**
- A pagination wrapper declared in the data layer despite being a domain return type, which forced
  the contract and 3 use cases to import the implementation.
- **2 contracts without `Result`** (the search-history ones), which dissolve errors into empty
  lists.
- A repository implementation constructing a Flutter `Color`: a presentation detail leaking all the
  way into the data layer.
