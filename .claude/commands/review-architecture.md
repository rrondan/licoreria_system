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

**Excluded: `AppLogger`'s own write failures** (`lib/core/logging/app_logger.dart`, the
`.catchError((_) {})` around the file append). Decided 2026-08-16: if the log itself cannot write,
there is nowhere left to report that failure without risking a crash in the app that exists to
diagnose crashes — a different kind of catch than silencing a business error. This is the only
exclusion P5 has; a new one elsewhere in the codebase is a finding until reasoned through here the
same way.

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
The one exception is "Salidas sin venta": it reads the product's name, and nothing else, from
`products`, because `stock_movements` keeps none (BR-100). Do not report it.

**P10 — Printing blocking a sale.**
Any path where a printing failure rolls back, blocks or prevents completing a sale. The sale is
persisted first; the receipt is enqueued.

## Additional checks

**Relative imports.** Any `import` **inside `lib/`** whose path does not start with `package:` or
`dart:`, which includes a file of the same folder (`import 'other.dart'`), not only `'../` and `'./`.
They must all be absolute (ADR-0001, rule 5):

```bash
grep -rnE "^import ['\"]" lib --include=*.dart | grep -vE "['\"](package|dart):"
```

A barrel's `export` of its own folder is not a finding (same rule).

Scoped to `lib/` on purpose, and this is not a leniency. Dart exposes a `package:` URI only for
`lib/`, so a test importing `test/support/` has no absolute form available — the import is
relative because it cannot be anything else. `always_use_package_imports` is enabled as an **error**
in `analysis_options.yaml` and stays silent on those files for exactly this reason; the analyzer
already encodes the correct scope, and a check that contradicts it just teaches the reader to skip
the section. Flag a relative import in `test/` only if the target lives under `lib/`, which *does*
have a package URI and *is* a violation.

**Event naming.** BLoC events not in the past tense.

**Incomplete barrels.** Features with a `presentation/widgets/` missing any of the four barrels, or
where a barrel does not export everything in its folder.

**Glossary.** Domain concepts **named** with a term from the "false friends" table in
`docs/product/02-glossary.md` — `Presentation`, `Container`, `Cold`, `Waste`, `Cancel`, `Credit`,
`MinStock` — or named with words that are not in the glossary at all. Spanish identifiers are a
violation on their own: the code is in English, with the exceptions listed in
`docs/product/lexicon.md` §8.

**Search for the term as a domain identifier, not as a substring.** What the table forbids is
calling a returnable a `Container`, not using Flutter's `Container` widget — the entry exists
*because* that widget occupies the name. So look for:

- a declaration: `class Container`, `Presentation`, `enum Cold`, a field or parameter named with
  one of the terms;
- any occurrence of the term inside `domain/`, where a Flutter type has no business being anyway;
- `AppColors.stockLow` and friends are not `MinStock`; the token names a colour, not the threshold.

Do **not** report `Container(` used as a widget in `presentation/`, `Colors.` matched inside
`AppColors.`, or the word appearing in a doc comment that explains the rule. A check that fires on
legitimate use is a check everyone learns to ignore, and then it stops catching the real thing.

**Transactions without outbox.** Syncable operations writing to the database without inserting
their corresponding row in `sync_outbox` within the same transaction.

**An outbox write outside `OutboxWriter`.** Any `into(...syncOutboxTable)` insert in `lib/` other
than in `lib/core/database/outbox_writer.dart` (ADR-0029, rule 5). A datasource calls
`OutboxWriter.write` inside its transaction; a private copy is the duplication D11 removed.

**Migrations without a test.** Every version in `drift_schemas/` must have its corresponding jump
test in `test/core/database/`. Report the missing ones.

**Invariants without a test.** Every `INV-XX` in `docs/domain/04-invariants.md` whose phase has
already been built must have a test naming it. Report the missing ones.

**Public declaration with no call site.** Any public class, method, getter or top-level function
in `lib/` that is referenced nowhere outside its own file and its own test.

This is the check that catches what no linter does: code that compiles, is tested, reads well, and
is used by nobody. It was added on 2026-08-15 after the Phase 0 review found two by hand —
`openInMemoryDatabase` and `BaseRepository.distinctValue`, both written by symmetry with something
that *did* have a consumer. Being tested is what makes them invisible: coverage says they are fine.

How to run it: for each public declaration, count references across `lib/` and `test/`, excluding
the file that declares it and its mirrored `_test.dart`. Zero is a finding.

**Excluded, and these are not loopholes — each one would otherwise generate a permanent false
positive that teaches the reader to skip the section:**

1. **The public surface of an algebraic type** — `Result` and `AppError`. ADR-0004's rule against
   helpers with no consumer governs *infrastructure helpers*: a getter wrapping a `switch`, a
   convenience nobody asked for. It does **not** govern what a type *is*. `Result` without `fold`
   and `flatMap` is an incomplete `Result`, exactly as `Option` without `map` would be, and
   ADR-0003 point 4 names them as part of the decision. Likewise `AppError.hardware` and
   `AppError.sync` stay while they have no producer, because ADR-0004 says removing a variant later
   means touching every exhaustive `switch` in the codebase. **State this distinction when
   reporting**, or the next run marks them again and somebody deletes them.
2. **DI entry points** — anything annotated `@injectable`, `@lazySingleton`, `@singleton`,
   `@module`, `@preResolve`, and `configureDependencies`. Their call sites are in generated code
   (`injection.config.dart`), which this check does not read.
3. **Anything `build_runner` consumes** — `Table` subclasses, `@freezed` classes, and every
   `part` file. A table class is referenced only from the `@DriftDatabase` list; a Freezed factory
   only from generated code.
4. **`main()`** and the widget entry point.
5. **Test support** (`test/support/`), which exists to be imported by tests and nothing else.
6. **Symbols annotated `@visibleForTesting`** — justified by construction. The annotation is the
   ecosystem's way of saying "public for testability, not as API", and the analyzer already
   reports any use from elsewhere in `lib/`. A symbol that carries it has declared its reason and
   has a machine enforcing it, which is strictly better than an exception argued in a review.

Anything excluded here is excluded because a *tool* cannot see its consumer, never because the
consumer is merely hypothetical. "Phase 2 will need it" is not an exclusion — it is the finding.

**Unreferenced `static const` members.** Every `static const` field on a `*Strings`, `AppColors`,
`AppSpacing` or `AppTextStyles`-shaped class — the token classes rule 7 exists to route every
literal through. Added 2026-08-16, after a session found four orphaned entries in `CatalogStrings`
by hand: a string defined for a piece of UI (a success toast, a badge, an intro line) that the
widget was never actually wired up to show. Each one compiled, and each one's *concept* had a real
test elsewhere, which is exactly why coverage did not catch it — the same blind spot the
public-declaration check above exists for, one level down, on class members instead of top-level
declarations.

How to run it: for each `static const` member of a `*Strings`/`AppColors`/`AppSpacing`/
`AppTextStyles` class touched by the diff, `grep` its qualified name (`ClassName.memberName`)
across `lib/`, excluding the declaring file. Zero is a finding. Skip members already flagged by
`flutter analyze`'s own unused-field lint if that ever covers public statics — today it does not,
which is the whole reason this check exists.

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
