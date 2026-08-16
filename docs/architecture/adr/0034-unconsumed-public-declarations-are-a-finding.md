# ADR-0034: Unconsumed public declarations are a finding, except on the public surface of algebraic types

Status: Accepted
Date: 2026-08-15

Refines the scope of ADR-0004's rule against helpers with no consumer. It does not change that
decision — the rule stands as written — it says which declarations it governs.

## Context

ADR-0004 added a rule derived from an observed failure: **no type-check helpers are declared unless
there is a real consumer**, because the reference project carried three getters
(`isNetworkError`/`isServerError`/`isUnknownError`) that were never called from anywhere.

Phase 0's architecture review turned that rule into a mechanical check — "public declaration with
no call site outside its own file and its own test" — and the check earned its place immediately.
It found `openInMemoryDatabase` and `BaseRepository.distinctValue`, both written by symmetry with
something that did have a consumer, both compiling, both tested. Being tested is exactly what made
them invisible: coverage reported them as fine.

On the same run it also flagged the **eight combinators of `Result`** — `map`, `mapError`,
`flatMap`, `fold`, `getOrElse`, `dataOrNull`, `errorOrNull` and the two async extensions. Phase 0
has no production call site for any of them, because the only command in the codebase is a barcode
lookup whose result the BLoC switches on directly.

That is a false positive, and it is a dangerous one. `Result` without `fold` and `flatMap` is not a
`Result` with unused methods; it is an incomplete `Result`. ADR-0003 point 4 lists them as part of
the decision. The same argument covers `AppError`: the `hardware` and `sync` variants have no
producer until phases 2 and 6, and ADR-0004 already says outright that they exist from v1 so that
adding them later does not force touching every exhaustive `switch`.

Without an explicit boundary the next review marks them again, and eventually somebody deletes
them — which is how a check that was right twice teaches people to ignore it the third time.

## Decision

An unconsumed public declaration is a finding. The **public surface of an algebraic type is
excepted**, and the criterion separating the two is:

| | Governed by ADR-0004 | Excepted by this ADR |
|---|---|---|
| What it is | An **infrastructure helper**: a convenience over something that already works | Part of **what the type means** |
| How it is justified | By a call site | By completeness of the type |
| If removed | Nothing else changes | The type is now incomplete and callers work around the gap |

Concretely, and enumerated rather than inferred:

1. `Result`'s combinators and `AppError`'s variants are excepted.
2. Everything else in `lib/` is governed by ADR-0004, including anything on `BaseRepository`,
   `BaseLocalDataSource` or a datasource that merely *looks* foundational.
3. **"Phase 2 will need it" is not an exception — it is the finding.** A declaration justified by a
   future consumer is justified by nothing that exists.
4. A symbol that is public solely so a test can reach it carries `@visibleForTesting`. The
   annotation states the reason and the analyzer enforces it, which is why it is excepted too.

The exceptions live enumerated in `/review-architecture`, alongside the check itself.

## Alternatives considered

**Delete the unused combinators and reintroduce them on demand.**
The consistent reading of ADR-0004, and it is what the check literally said to do. Rejected for two
reasons. First, it produces an incomplete type: a caller needing `flatMap` in Phase 2 finds `Result`
without it and either writes a nested `switch` — which is exactly the verbosity ADR-0003 accepted
the combinators to contain — or reintroduces it untested, under deadline, at the moment the code is
hardest to get right. Second, it gives the project an API whose shape changes every phase, so no
reader can learn `Result` once.

**Drop the check instead, and rely on review.**
Rejected on this session's own evidence: the check found two dead declarations that a careful human
review had not, in a codebase eight commits old with one author. ADR-0019's whole argument is that
spotting this class of thing by eye is not a reasonable use of human attention.

**Widen the exception to "anything foundational".**
Rejected because it is not a criterion, it is a mood. `distinctValue` was on `BaseRepository`, which
is as foundational as this codebase gets, and it was dead code. The boundary has to be about what a
type *is*, not about where it lives.

## Consequences

### Positive

- The check keeps its authority: it fires on real findings and stays quiet on `Result`, so nobody
  learns to skip its section.
- The distinction is written down before it is needed, rather than re-argued in each review — which
  is what this project's own incident log shows happens to decisions that live only as an absence.
- `@visibleForTesting` gets adopted as the standard way to say "public for testability", replacing
  an argument in a review with an annotation the analyzer checks.

### Negative and accepted costs

- **The boundary between "algebraic type" and "helper" is a judgement call**, and somebody can widen
  the exception to rescue code they do not want to delete. That is the real risk this decision takes
  on. It is mitigated by the exception being **enumerated explicitly in the command rather than
  inferred from a principle**: adding a type to the excepted list is a visible edit to a versioned
  file, which is a different act from quietly deciding that one's own class qualifies.
- The check needs a human or an agent to run it with judgement — it is prose, not a lint — so it
  runs at review time rather than on every save.
- Keeping tested-but-unused code has a maintenance cost: every refactor of `Result` touches eight
  methods and their tests, for a benefit that is not yet visible.
