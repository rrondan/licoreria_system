# ADR-0033: Deduplicate reactive reads at the repository boundary

Status: Accepted
Date: 2026-08-15

Complements ADR-0022. It does not correct it: ADR-0022 decides *that* live reads are streams, this
one decides *where* those streams are deduplicated.

## Context

ADR-0022 established that live UI reads are `Stream<T>` built with drift's `watch`, and that "the UI
updates itself; there are no reload events". That is right, and it is what the POS needs. What it
left unstated is that the deduplication this implies is not free.

The `@UseRowClass` spike of 2026-08-15 measured two behaviours that were assumed rather than
verified. Both were reproduced identically in the two variants of ADR-0023, so neither depends on
that choice.

**1. `watch()` does not deduplicate.** It re-emits on every write to a watched table, including a
write that leaves the resulting rows byte-for-byte identical. The measurement: a stream over
`products`, then an insert, then a write of the same value to the same row, then a write of a
different value. Expected three emissions, got **four**. The redundant pair was structurally equal.

**2. Structural equality is necessary but not sufficient.** The obvious fix — `.distinct()` — absorbs
nothing on its own, because the value flowing through the stream is a `List<Product>`, and `List`
equality in Dart is identity. Two distinct lists holding equal elements are not `==`. Adding an
element-wise comparator brought the same scenario back to the expected three emissions.

Left unaddressed, every BLoC watching a table rebuilds on every write to that table, related to its
query or not. In the POS the write rate is highest exactly when responsiveness matters most: the
cart, where each scanned item writes stock movements while the product grid and the cart total are
both watching.

Mandatory structural equality (ADR-0023 rule 1, inherited from ADR-0008) is what makes the fix
possible at all. It is not what makes it happen.

## Decision

**Reactive reads are deduplicated in the repository**, before the stream crosses into `domain/`.

1. Every `Stream<T>` a repository exposes is deduplicated with an element-wise comparison. A
   repository that returns a raw `watch()` is incomplete.
2. The comparator is provided once by `BaseRepository`, alongside the reactive-read helper, so it is
   not reimplemented per feature. Features call it; they do not write list comparisons.
3. The BLoC assumes the stream is already deduplicated and does not defend itself against repeated
   states.

This is the same reasoning as ADR-0009, which centralizes error mapping in `BaseLocalDataSource`: a
rule that must hold at every one of N call sites belongs in the one place all N of them go through.

## Alternatives considered

**Deduplicate in each BLoC.** The one that was hardest to reject, because it is where the cost is
felt and it needs no shared infrastructure. It also has a real argument in its favour: only the BLoC
knows which fields its UI actually renders, so it could deduplicate on a projection and absorb more
than a whole-entity comparison ever will.

Rejected on the project's own evidence. This is precisely the shape of rule that the reference
project failed to sustain: a correctness step, invisible when omitted, required at every call site.
That codebase applied its own prescribed mapping convention 1 time out of 21 (ADR-0008), and left 12
of 17 entities with no equality at all. A rule that must be remembered N times will be remembered
fewer than N times, and the failure here is silent — a BLoC that rebuilds too often looks like it is
working. If a specific screen later proves it needs a narrower projection, it can narrow it on top
of an already-deduplicated stream; the reverse is not available.

**Do not deduplicate.** Defensible in a 50-to-70-product catalog on a single PC — the wasted
rebuilds are cheap in absolute terms. Rejected because ADR-0022's promise of a self-updating UI turns
into visible jitter exactly where the app is busiest, and because the cost of adding it later is
touching every repository that already exists.

**Deduplicate in the datasource.** Tempting, since it sits closest to drift and would catch it at the
source. Rejected because ADR-0024 makes the **repository** the public boundary of the data layer:
the datasource's job is to map infrastructure exceptions into `AppError` (ADR-0009), and the
repository's job is to hand the domain something it can consume. A datasource that also owned stream
semantics would be doing repository work, and the transactional methods of ADR-0024 — which compose
several datasources — would have no single place to deduplicate their combined result.

**Rely on drift emitting distinct values.** Not an alternative, an assumption that was checked and is
false. Recorded here because it is what everyone expects `watch()` to do.

## Consequences

### Positive
- ADR-0022's guarantee becomes real: a BLoC state changes when the data changed, not when the table
  was written.
- One place to fix, one place to test. The comparator gets its own test rather than being implicitly
  exercised through N features.
- The cost is paid where the reason lives. A repository already knows it is a reactive read; a BLoC
  would have to be told.

### Negative and accepted costs
- **Every reactive read now pays a list comparison on every emission.** Bounded by the catalog scale
  the data model assumes — 50 to 70 products — but it is real work on the UI thread, and it grows
  with the result set of the widest query, not with what changed.
- **A wrong comparator produces a UI that does not update**, and that is a worse failure than an
  extra rebuild: it is silent, it looks like a data bug rather than a stream bug, and it will be
  investigated in the wrong layer. This is the main risk the decision takes on. It is contained by
  the comparator being one shared, tested function instead of one per feature.
- Deduplication happens after drift has already re-run the query, so it saves the rebuild, not the
  read. Suppressing the query itself is not available at this layer.
- One more thing `BaseRepository` owns, and one more reason a feature cannot bypass it.
