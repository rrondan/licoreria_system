# ADR-0012: Centralize text in per-feature constant classes, with no i18n

Status: Accepted
Date: 2026-08-12

## Context

The POS is for a single Spanish-speaking user in a liquor store. There is no multi-language
requirement, now or foreseeably. But there is text that must be consistent and easy to adjust: UI
labels, actionable error messages ("out of paper", "insufficient stock") and — critically — the
**content of the printed receipt**, which may carry business or tax requirements.

The reference project has no i18n at all (verified: no `.arb`, no `l10n.yaml`, no
`flutter_localizations`; `intl` is used only to format dates and numbers) and resolves text with
constant classes: one shared and one per feature. The pattern is reasonable, but compliance is
partial: 19 literals stayed in `presentation/` and 16 in `data/`. The most striking case is its
login screen, which uses 5 raw literals **even though its strings class exists**.

## Decision

Centralize all visible text in static constant classes, **without** setting up internationalization
infrastructure.

1. `core/constants/app_strings.dart` → shared text: common actions (Cancel, Save), generic error
   messages, units.
2. `features/<slice>/constants/<slice>_strings.dart` → all text belonging to the feature: titles,
   labels, hints, that feature's error messages.
3. The **printed receipt's** text lives in its own class (`ReceiptStrings`, or the printing
   feature's file), not scattered through the ESC/POS code. Changing "Gracias por su compra" must not
   require touching printing logic.
4. **No literal visible text outside those classes.** This also applies to error messages
   constructed in datasources and repositories — the point where the reference project failed 16
   times.
5. The placeholder interpolation helper is kept
   (`AppStrings.replace(text, {'key': value})`) for messages with variables, instead of
   concatenation.
6. `intl` is used **only** to format dates, numbers and currency (soles), never as a translation
   mechanism.

Setting up `flutter_localizations` + `.arb` files is **rejected**. If it is ever needed, the constant
classes are a contained migration point: their keys are already the text catalog.

Note that the UI language is Spanish while the code is English (see `CLAUDE.md`). These constant
classes are precisely the boundary: English identifiers, Spanish values.

## Alternatives considered

**Full i18n with `flutter_localizations` and `.arb` files from the start.**
Rejected as over-engineering for one user and one language. It adds codegen, one file per language,
the need for `BuildContext` to obtain any text (which prevents `const` constants and complicates
messages generated in the data layer) and plural/gender complexity that is not needed here. The cost
would be paid on every new string, for the life of the project, against a hypothetical benefit. Rule
4 keeps the migration door open at low cost.

**Literal text directly in the widgets.**
Rejected because it scatters the app's vocabulary and makes it impossible to review consistency or
fix a term globally. The reference project demonstrates the concrete effect: the same three status
labels are hardcoded **in two different features**, so renaming one would leave the app
inconsistent. On a printed receipt that kind of slip is visible to the customer.

**A single global strings file.**
Rejected because it becomes an enormous, highly contended file, and because it breaks ADR-0001's
vertical slice isolation: a feature should not need to touch a shared file to add its own title.
Partitioning per feature keeps local things local. Accepted cost: deciding in each case whether text
is shared or feature-specific, and that judgement is sometimes wrong (in the reference project, one
feature ended up importing another's strings).

## Consequences

### Positive

- All text is locatable and reviewable in a handful of files per feature.
- No `BuildContext` needed to obtain text: error messages can be built in the data layer, which is
  where they are born (ADR-0009).
- `const` constants, with no runtime or codegen cost.
- The receipt text is kept separate from the printing logic (rule 3), which is the most fragile and
  least touchable part of the system.
- Migrating to i18n later is mechanical: the keys already exist.

### Negative and accepted costs

- **There is no i18n**: if the requirement appeared, every access point would have to be rewritten.
  Accepted as a conscious decision, not an omission (unlike the reference project, where it simply
  was never considered).
- Rule 4 is the one most often broken in practice: the reference project accumulated 35 violations
  and, worst of all, they occur where writing the literal is marginally faster. It needs support
  from review and, if feasible, from a lint (ADR-0019).
- Deciding "shared vs feature" adds a micro-decision per string and generates edge cases.
- Constant classes grow with no internal structure; grouping them into sections with comments keeps
  them navigable.
- Text lives in the code, so adjusting it requires recompiling and redistributing the app on the
  client's PC. ADR-0031 fixes packaging with Inno Setup; there is no auto-update, so a text change
  means an assisted reinstall.

## Empirical evidence

From the audited codebase, across 9 features:

**The pattern, adopted in 8 of 9 features**
- A shared strings class of 136 lines, plus one class per feature, with keys as `static const`.
- A placeholder interpolation helper in the shared class, which is kept (rule 5).
- Error messages built from the strings class inside the data layer: exactly the pattern rule 4
  requires for datasources.
- **Absence of i18n verified**: no `.arb`, no `l10n.yaml`, no `flutter_localizations` in the
  dependencies, no localization delegates in the entry point. `intl` appears only in date, number
  and currency formatting utilities.

**What motivates rule 4 — 35 violations**
- **19 literals in `presentation/`.** The most revealing case: 5 raw literals in a screen that
  **already had its strings class created** — the file existed and went unused.
- **16 literals in `data/`**, spread across 3 datasources. That is where nobody looks, which is why
  rule 4 mentions them explicitly.
- Leaks in every other layer too: one literal in a `domain/` entity, one inside a mapping, one in a
  BLoC and three in `core/`'s router.
- One feature importing another's text constants, which also violates ADR-0001 rule 4.
