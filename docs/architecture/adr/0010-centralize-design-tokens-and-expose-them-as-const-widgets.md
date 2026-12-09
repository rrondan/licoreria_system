# ADR-0010: Centralize design tokens and expose them as preconstructed const widgets

Status: Accepted; palette and typography values amended by ADR-0037
Date: 2026-08-12

## Context

The POS UI is dense and repetitive: product grids, cart lines, totals, checkout modals, receipt
preview. Without tokens, that density produces dozens of magic values and a visually inconsistent
interface that is also impossible to readjust globally.

A Flutter codebase audited before this project offers the most valuable and most measurable evidence
in the whole analysis, because in it **the same rule ("never hardcode") had opposite outcomes
depending on the design of the token's API**:

| Token | API offered | Violations across 316 files |
|---|---|---|
| Typography | ready-to-use named styles | **2** |
| Color | color constants only | **15** |
| Spacing | constants **and preconstructed const widgets** | 47 `SizedBox` + 45 `EdgeInsets` |

The lesson is not "the rule works" or "the rule fails": it is that typography discipline is nearly
perfect because its token **covered every real case**, while spacing fails where the token was
missing (`height: 2`, `height: 6` have no equivalent in the scale) and color fails because there
were colors in use that were **never declared**: two concrete values appear 8 times copied across 5
files without being in the palette.

## Decision

Centralize every token in `core/design_system/theme/` (`AppColors`, `AppSpacing`, `AppTextStyles`,
`AppTheme`) and **design the API so that the correct use is more convenient than hardcoding**.

1. `AppSpacing` exposes the numeric scale **and also** preconstructed `const` widgets
   (`AppSpacing.verticalMD`) and ready-made `EdgeInsets` (`AppSpacing.paddingLG`,
   `AppSpacing.horizontalPaddingMD`). This is the pattern replicated as-is.
2. `AppTextStyles` exposes styles named by role and size, covering **every** case in the design. A
   missing style is added to the token, not written inline.
3. `AppColors` is the **only** source of color. New rule: **no color may be used without being
   declared**. If a new value appears, it is declared first.
4. `AppTheme.lightTheme` centralizes per-component appearance (inputs, buttons, card, divider) and
   the `WidgetState` states (hover, disabled, focused). On desktop, **hover is a first-class state**,
   not an extra: there is a mouse.
5. Forbidden in `lib/` outside `theme/`: `Color(0x…)`, `TextStyle(`, `fontSize:`,
   `SizedBox(height: <n>)`, `EdgeInsets.*(<n>)`. Verified by lint/CI (ADR-0019), not only by review —
   that is the difference between 2 and 47 violations.
6. If a token is missing, **the token is added**; no local exception is made. The absence of
   `height: 2` from the scale was a direct cause of violations in the audited codebase.

The responsive machinery for 3 device classes (mobile/tablet/desktop) from that project is dropped:
the target is desktop. The ability to **adapt to window resizing** is kept, which is a different
problem and does apply.

## Alternatives considered

**Using only `Theme.of(context)` and Material's `ColorScheme`, with no token classes of our own.**
Rejected because `ColorScheme` does not cover a real design's vocabulary (neutral scales N0-N900,
feedback colors, receipt status colors) and because it requires `BuildContext` for any value, which
prevents `const` constants and therefore loses the performance advantage of const widgets. The
reference project uses **both**: its theme maps the tokens onto `ColorScheme` and the widgets use
the tokens directly. That combination is what is adopted.

**Tokens as loose numbers in a constants file** (`const double spacingMd = 16;`).
Rejected on direct evidence: that is exactly what happens with color (constants only) and it has 15
violations, against typography's 2, which offers ready-made objects. Writing
`SizedBox(height: AppSpacing.md)` is longer than `SizedBox(height: 16)`, so the bare constant **does
not win** on convenience; `AppSpacing.verticalMD` does. The ergonomics of the API determine
compliance.

**An external design system package, or plain Material 3 with no customization.**
Rejected because the receipt, the sales grid and the cash states have visual requirements of their
own, and because an external package introduces a dependency on the project's most volatile layer
(appearance). Accepted cost: maintaining the design system is our own work.

## Consequences

### Positive

- Changing the spacing scale or the palette means editing one file, with global effect.
- Preconstructed `const` widgets reduce unnecessary rebuilds as well as improving ergonomics.
- Rule 3 heads off the most silent form of debt observed: colors in use that nobody declared and
  that get copied between files.
- The centralized `ThemeData` gives consistent hover/disabled, which on desktop is visible
  constantly.
- It enables a dark theme later without walking the whole UI (though it is not implemented now).

### Negative and accepted costs

- Maintaining the design system is continuous work: every new visual need requires deciding whether
  to add a token or whether this is a legitimately unique case.
- Rule 6 creates pressure to inflate the scale until it loses its function as a constraint.
  Counterweight: adding a token requires a design justification, not one-off convenience.
- Rule 5's lints will produce false positives: `height:` on a `Container`, `Image` or icon is
  legitimate sizing, and in the audited codebase there are 147 mostly-correct uses against 47
  violations. The rule must target `SizedBox`/`EdgeInsets`/`Color`/`TextStyle`, not any number.
- An in-house design system does not have the accessibility coverage or the edge-case handling of a
  mature package.
- The reference project reached ~90 widgets in its design system; without pruning, that surface
  grows faster than its actual use.

## Empirical evidence

From the audited codebase, across 316 hand-written Dart files:

**The pattern replicated, and the proof that ergonomics determine compliance**
- The spacing token exposes three things at once: the numeric scale (`xs`…`xxxl`), **preconstructed
  `const` widgets** (`verticalXS`…`verticalXXXL`, `horizontalXS`…) and ready-made `EdgeInsets`. It
  is the core of this decision.
- The theme maps the tokens onto M3's `ColorScheme` and defines per-component appearance (input,
  snackbar, appbar, card, divider, checkbox) with `WidgetState` resolution for hover and disabled.
- **Measured outcome of a well-designed API: only 2 `TextStyle`/`fontSize` violations across 316
  files**, and both inside a single mobile navigation component.

**What motivates rules 3, 5 and 6**
- **15 hardcoded colors.** Two of them **duplicate a token that already existed** (the feedback
  green and amber): the developer did not find the token, or did not look.
- **2 colors in use never declared in the palette, copied across 5 different files** — the shadow
  pair. It is invisible debt: it appears in no design inventory.
- **47 `SizedBox` + 45 `EdgeInsets` with numeric literals.** The worst concentrations are in list
  and skeleton components (13+3 and 9+6 in two files).
- A violation **acknowledged in a comment in the code itself** (`// design-specific padding` next to
  an `EdgeInsets.all(6.0)`): an unmistakable sign that the token was missing, which is exactly what
  rule 6 corrects.
- Hardcoded colors even in `core/`, inside the router's error screen.
