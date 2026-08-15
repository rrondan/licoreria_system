---
description: Audits the code against the project's 10 prohibitions and reports violations with paths
argument-hint: [path or feature to audit; empty = uncommitted diff]
---

You are going to audit code against this project's conventions. Scope: $ARGUMENTS
If no scope was given, audit the uncommitted diff (`git diff HEAD`).

Each prohibition in this list corresponds to a real, measured failure found in the forensic audit
of the reference project. They are not style preferences.

## Audit rules

- **Verify, do not assume.** Every finding carries `path/file.dart:line`. No path, no finding.
- **Fix nothing.** Report only. I decide what gets corrected.
- **Do not flatter.** If the code is clean, say so in one line and move on. If you find nothing in
  a category, write `no findings` and continue.
- If you are unsure whether something is a violation, report it as `uncertain` with your reasoning;
  do not discard it.

## The 10 prohibitions

**P1 — Contaminated `domain/`.**
Search `lib/features/*/domain/` for any import of `flutter/`, of `data/`, of `core/design_system/`,
or of another feature. Report each one.

**P2 — Entities that are not Freezed.**
Every class in `domain/entities/` must be `@freezed`. **No alternatives**: `Equatable`,
hand-written `==`/`hashCode` and plain classes are violations even if they compare every field
(ADR-0023, rule 1). Report each one, and flag separately those that also have partial equality or
none — those are already broken today, not merely off-convention.

**P3 — Money in `double`.**
Search for `double` in any field, parameter or variable representing amounts, prices, costs, totals
or surcharges. Everything must be `int` in céntimos.

**P4 — Decimal quantities.**
Same as P3 for stock, quantities, factors and units.

**P5 — Silenced errors.**
Search for `catch` blocks returning an empty list, `null`, a default value, or not propagating. In
particular `catch (_) => []`.

**P6 — Domain data in `shared_preferences`.**
Search for writes to prefs holding business data, or serialized JSON used as a substitute for a
table. Prefs are for app preferences only.

**P7 — Hardcoded values.**
- `Color(0x...)` or `Colors.*` outside `core/design_system/theme/`
- `TextStyle(` or `fontSize:` outside `AppTextStyles`
- `SizedBox(height:` / `width:` with a numeric literal, and `EdgeInsets.*(n)` outside `AppSpacing`
- Literal user-facing strings in `presentation/` or `data/` outside the `*Strings` classes

Count the occurrences per category as well as listing them.

**P8 — Empty use cases.**
A use case whose `call()` only forwards a single line to the repository, without validating,
orchestrating or composing, does not justify its existence. List them.

**P9 — Live joins in reports.**
Any historical report query reading from `products` or `packagings` instead of the snapshots in
`sale_lines`. This is the one that breaks reports silently, months later.

**P10 — Printing blocking a sale.**
Any path where a printing failure rolls back, blocks or prevents completing a sale. The sale is
persisted first; the receipt is enqueued.

## Additional checks

**Relative imports.** Any `import '../` or `import './`. They must all be absolute.

**Event naming.** BLoC events not in the past tense.

**Incomplete barrels.** Features with a `presentation/widgets/` missing any of the four barrels, or
where a barrel does not export everything in its folder.

**Glossary.** Identifiers using terms from the "false friends" table in
`docs/product/02-glossary.md` — `Presentation`, `Container`, `Cold`, `Waste`, `Cancel`, `Credit`,
`MinStock` — or domain concepts named with words that are not in the glossary at all. Spanish
identifiers are a violation on their own: the code is in English, with the exceptions listed in
`docs/product/lexicon.md` §8.

**Transactions without outbox.** Syncable operations writing to the database without inserting
their corresponding row in `sync_outbox` within the same transaction.

**Migrations without a test.** Every version in `drift_schemas/` must have its corresponding jump
test in `test/core/database/`. Report the missing ones.

**Invariants without a test.** Every `INV-XX` in `docs/domain/04-invariants.md` whose phase has
already been built must have a test naming it. Report the missing ones.

## Report format

```
## Summary
<N> blocking violations, <N> uncertain, across <N> files.

## Blocking
### P1 — contaminated domain/
- `lib/features/sale/domain/entities/cart.dart:3` — imports flutter/material.dart

### P7 — hardcoded values
Colors: 4 · Spacings: 12 · Strings: 7
- `lib/features/sale/presentation/pages/sale_page.dart:88` — Color(0xFF2BBA14), exists as AppColors.success
...

## Uncertain
...

## No findings
P3, P6, P10
```

Finish with the most useful conclusion you can give in two sentences: what the dominant failure
pattern is and what caused it. If automated enforcement (lints, CI) could have caught any of what
you found, say so.
