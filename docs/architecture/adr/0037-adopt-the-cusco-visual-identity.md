# ADR-0037: Adopt the Cusco visual identity

Status: Accepted
Date: 2026-12-09
Accepted: 2026-12-09, when PR #3 was approved and merged into `main` (`2b91f0a`). Proposed until then.

> **Scope.** This ADR replaces the **values** of ADR-0010's palette and typography. It does not touch
> ADR-0010's **API**: token names, the `AppColors` / `AppTextStyles` / `AppSpacing` split, the const
> widgets and rule 5's bans all stay. ADR-0010 is amended, not superseded.

## Context

ADR-0010 shipped a placeholder palette: a cool grey ramp, a corporate blue `primary` (`#1F5F8B`), and
Roboto, a font the app never bundled and Windows does not ship, so the desktop build silently fell
back to Segoe UI. It worked, and it looked like any admin panel. Nothing in it said *this store*.

A redesign was drawn as a design canvas
([Licorería Cusco — rediseño del POS](https://claude.ai/artifact/KyfviVHW5hwWYf7WB7A3Ng#page-dcb81aee8d83)):
eight screens: the five Phase 1 screens (catalog, product form, quick add, bulk load, categories)
and three Phase 2 screens (sale, payment, cash close). Its concept is **Cusco's materials**, not its
postcards:

| Material | Token | Value |
|---|---|---|
| *Cal*, the lime wash on colonial walls | `background` (`n50`) | `#F6F2EA` |
| *Teja*, the roof tile | `primary` | `#A8471F` |
| *Andesita*, the Inca stone | `textSecondary` (`n600`) | `#55584F` |
| *Piedra de noche*, the same stone after dark | `textPrimary` (`n900`) | `#1E1F1C` |
| San Blas blue, the doors and balconies | `info`, `focus`, `chilled` | `#1F4E8C` |
| *Maíz*, the corn | `corn` | `#F6C453` |

> **About the link (owner, 2026-12-09, PR #3 review S12).** The canvas is a private claude.ai
> artifact, so public readers of this repository cannot open it. It holds **seed data only**.
> "Licorería Cusco" is its working title, taken from the city the store is in; it is not the
> store's trade name, which has not been chosen. When it is, it goes into the first-run wizard,
> never into this repository.

One decorative element only: a thin **tocapu stripe** under the top bar. No llamas, no chakana, no
rainbow flag, no textile patterns behind content. A counter screen is a tool; the identity lives in
the colours, the type and one stripe.

Three constraints shaped how the design lands in code:

1. **Text must pass WCAG AA (4.5:1), measured, not eyeballed.** A design canvas is checked by eye on
   a calibrated monitor. The store's PC is a budget panel under a fluorescent tube.
2. **ADR-0034:** a token nobody consumes is a finding. The design draws Phase 2 screens (sale,
   payment, cash close) whose sizes and colours have no Phase 1 consumer yet. Those are specified
   here and added when their screen is built, not before.
3. **Layout is a separate decision.** The design also redraws every screen's layout. The Phase 1
   layouts landed in the same PR but are decided in ADR-0038, so this ADR stays about values. The
   dark top bar with persistent tabs, the 48 px scanner field and the larger radii stay deferred and
   are reported below as mismatches.

## Decision

### 1. Palette — old → new

Token names are unchanged. Values follow the design; where the design was silent, the value is
derived and measured.

| Token | Before (ADR-0010) | After | Note |
|---|---|---|---|
| `n0` | `#FFFFFF` | `#FFFFFF` | |
| `n50` | `#F7F8FA` | `#F6F2EA` | cal |
| `n100` | `#EDEFF3` | `#EDE6DA` | design's row divider |
| `n200` | `#DDE1E8` | `#E4DDD0` | design's card border |
| `n300` | `#C3C9D4` | **removed** | no consumer once `borderStrong` moved to `n400` (ADR-0034) |
| `n400` | `#9AA2B1` | `#948B7A` | control edges and disabled text; 3.37:1 on white, 3.02:1 on cal (review decision 1) |
| `n500` | `#6E7787` | `#6A6C63` | derived; 4.78:1 on cal |
| `n600` | `#515A69` | `#55584F` | andesita |
| `n700` | `#3A424F` | **removed** | no consumer (ADR-0034, review decision 5) |
| `n800` | `#262D38` | `#2A2B27` | derived |
| `n900` | `#151A22` | `#1E1F1C` | piedra de noche |
| `primary` | `#1F5F8B` | `#A8471F` | teja |
| `primaryDark` | `#16455F` | `#8C3A18` | teja, hover/pressed |
| `primaryLight` | `#E3EFF7` | `#F7E7DF` | derived; teja text on it 4.87:1 |
| `success` | `#2E7D4F` | `#2F6B3F` | |
| `successSurface` | `#E6F4EC` | `#E5F0E6` | |
| `warning` | `#B26A00` | `#7A4F00` | old value was 4.24:1 as text on white, a fail |
| `warningSurface` | `#FDF1DF` | `#FDF1DF` | unchanged |
| `danger` | `#C0392B` | `#8A1C2B` | |
| `dangerSurface` | `#FBEAE8` | `#FBE9EA` | |
| `info` | `#2A6F97` | `#1F4E8C` | San Blas |
| `infoSurface` | `#E7F1F7` | `#E3EEF8` | |
| `surfaceMuted` | `n100` | `#FBF9F5` | design's totals panel; was a grey |
| `divider` | `n200` | `n100` | the design separates rows more softly than cards |
| `hoverOverlay` | `primary` @ 6 % | `info` @ 6 % | interaction is blue, see rule 3 |
| `focusOverlay`, `pressedOverlay` | `primary` @ 12/16 % | **removed** | no consumer (ADR-0034, review decision 5) |
| `inactive` | `n400` | `n600` | **fix**: the old value was 2.57:1 on white, used as text |

Aliases whose target changed but whose definition did not (`background`, `surface`, `border`,
`textPrimary`, `textSecondary`, `textMuted`, `textDisabled`, `onPrimary`, `textOnPrimary`,
`disabledSurface`, `stockLow`, `stockEmpty`) follow their target. `stockHealthy` was **removed**: once
ADR-0038 drew healthy stock with no pill, nothing consumed it (ADR-0034, review decision 5).

**Tokens added**, each consumed in this PR:

| Token | Value | Consumer |
|---|---|---|
| `corn` | `#F6C453` | `inheritedBadge`, `tocapuStripe` |
| `onDanger` | `n0` | `StockBadge`, negative stock |
| `borderStrong` | `n400` | input borders, outlined buttons, chips, the off switch |
| `focus` | `info` | focused input border, outlined button hover, the selected catalog row's bar |
| `link` / `linkHover` | `info` / `#163A6A` | `TextButton` |
| `selectedSurface` | `infoSurface` | the selected catalog row, the chosen category in quick add |
| `chilled` / `chilledSurface` | `info` / `infoSurface` | catalog table and detail pane, packaging card |
| `returnable` / `returnableSurface` | `success` / `successSurface` | catalog table and detail pane, "Envases que incluye" chips |
| `defaultBadge` / `onDefaultBadge` | `n900` / `n50` | packaging row's "Por defecto" pill |
| `inheritedBadge` | `corn` | quick add's "Heredado" chips |
| `tocapuStripe` | `[primary, corn, info, n50]` | the app bar's bottom edge |

### 2. Semantic rules

These are rules, not suggestions. A widget that needs one of these meanings uses the semantic token,
never the raw colour behind it, so the meaning survives the night set.

1. **Chilled is always San Blas blue** (`AppColors.chilled`). Cold is blue on every screen: the
   product card, the packaging row, and in Phase 2 the cart line and the surcharge on the ticket.
2. **Returnables are always green** (`AppColors.returnable`). Green means "this comes back", which
   is what a returnable bottle does. It is not "success" by coincidence: an empty crate handed back
   is the good outcome.
3. **Teja is the call to action, blue is where you are.** `primary` fills the one button that
   commits (Guardar, Cobrar). Focus, hover, selection and links are blue. On a keyboard-driven
   counter, "where the cursor is" must never look like "the button that charges".
4. **Stock states** (BR-23, stock may go negative):

   | State | Rendering |
   |---|---|
   | Healthy | no note |
   | Low (≤ minimum) | `stockLow` text on `warningSurface` |
   | Out (0) | `stockEmpty` text on `dangerSurface` |
   | **Negative** | `onDanger` text on **solid** `stockEmpty` |

   Negative is the only stock state drawn solid: it means the system and the shelf disagree, and
   somebody must count.
5. **Corn is for what the system filled in for you**: inherited values in quick add, and in Phase 2
   the shortcut keys on the dark bar. It is never a warning: warning is `#7A4F00`, a brown that reads
   as text.
6. **Pills that carry a meaning are filled; neutral marks are outlined.** Chilled and returnable
   sit on their semantic surface, "Por defecto" is solid ink, "Heredado" is corn. `Inactivo` and
   `Solo compra` keep `InfoChip`'s outlined 10 % tint in `n600`, the design's "Último" look.

### 3. The tocapu stripe

> **Amended 2026-12-10 (§10):** the shell draws the stripe under its dark bar; the `AppBar` no
> longer does.

A 6 px (`AppSpacing.xs`) band along the bottom edge of every `AppBar`, drawn by a private
`ShapeBorder` in `app_theme.dart`, so no screen has to remember it. It repeats teja 14 px, corn 6 px,
San Blas 14 px, cal 6 px: the design's `.tocapu` gradient, segment for segment. It is the only
decoration in the theme. A second decorative element needs an amendment to this ADR.

### 4. Typography

**Archivo** (Omnibus-Type, SIL Open Font License 1.1), weights 400/500/600/700/800, bundled under
`assets/fonts/archivo/` with its licence. No runtime fetching: the store's PC is offline
(`google_fonts` would fail silently and fall back). Archivo is the design's choice. It is a compact
grotesque, which helps long product names ("Cerveza Pilsen 650ml retornable") stay on one line, and
all five bundled weights carry **tabular figures** (`tnum`), checked in the font files. Every money
and quantity style (`price`, `quantity`) sets `FontFeature.tabularFigures()`, so prices
align on the decimal point in lists. A test asserts it.

The design uses fifteen sizes. They map onto the existing roles as follows:

| Design size | Where in the design | Role | Before → after |
|---|---|---|---|
| 11 | pills, stock notes | `badge` | 11/600 → **11/700**, no letter-spacing |
| 12 | captions, stat labels | `caption` | unchanged 12/400 |
| 13 | form labels, secondary lines | `label`, `bodySmall` | label 12/600 → **13/600**; bodySmall unchanged |
| 14 | body, list rows, prices in rows | `body*`, `error`, `price`, `quantity` | unchanged |
| 15 | buttons, inputs, card titles | `button`, `input`, `inputHint`, `cardTitle` | button 14 → **15/600**; input/hint 14/400 → **15/500**; cardTitle 600 → **700** |
| 20 | section titles, detail price | `sectionTitle` | 18/600 → **20/800**. `priceLarge` had no consumer and was removed (review decision 5); ADR-0038 re-adds it at 17/800 for the detail pane's packaging cards |
| 26 | page titles | `pageTitle` | 24/600 → **26/800** |
| 16, 17, 18, 19, 22 | category rows, bulk-load card titles, scanner field, the bar's wordmark, the Cobrar button, the sale header | — | no role: see below |
| 24 | quick add's title; catalog's stock stat | `statFigure` (ADR-0038) for the stat | see mismatch 5 |
| 44, 64 | sale total, change due | — | Phase 2 |

*Why reuse instead of adding.* The roles exist so that a screen asks for a meaning, not a size. The
design's 16–19 px sizes are each used on one screen for one element, most of them Phase 2. Adding
`bodyLarge`, `titleSmall`, `buttonLarge` and friends now would be five tokens with no consumer
(ADR-0034). Where a Phase 1 screen draws one of them (category rows at 16, the bulk-load card title
at 17), the screen keeps the role it already used and the difference is reported here.

*Roles specified for Phase 2, not added now:*

| Role | Spec | Consumer |
|---|---|---|
| `totalDisplay` | 44/800, tabular, letter-spacing −0.01 em | sale screen and payment dialog total |
| `changeDisplay` | 64/800, tabular, height 1.0, `corn` on the dark bar | change due in the payment dialog |
| `buttonLarge` | 19/700 | the 60 px Cobrar button |

### 5. Night set — planned, implemented later

**No dark theme code ships with this ADR.** CLAUDE.md says "light theme only" and this PR keeps it.
The store does trade until 1 a.m. (ADR-0030), and a cal-white screen at full brightness in a dim shop
is the next request this palette will get, so the night values are fixed and measured now, while the
design is fresh, rather than improvised later.

| Role | Night value |
|---|---|
| `background` | `#141512` |
| `surface` | `#1E1F1B` |
| `surfaceMuted` | `#262722` |
| `textPrimary` | `#F2EDE3` |
| `textSecondary` | `#BDB6A8` |
| `textMuted` | `#A39D90` |
| `primary` | `#B85023` (teja lifted until white on it passes) |
| `primaryDark` (hover) | `#A8471F` |
| `info` / `focus` / `chilled` | `#8DB4EA`, surface `#1A2940` |
| `corn` | `#F6C453` (unchanged) |
| `success` / `returnable` | `#8CC79A`, surface `#1B2E21` |
| `warning` | `#F2C46D`, surface `#33270F` |
| `danger` | `#F2949C`, surface `#3B1A1F` |
| negative stock (solid) | `#9E2333` with white text |

The first night teja tried, `#C4582A`, gave white text 4.40:1 and was rejected; `#B85023` is the
first shade toward the light teja that passes.

**What implementing it will cost.** Widgets read `AppColors.x` statics directly; that is ADR-0010's
API and it is the one light-only assumption in the code. A night theme needs those reads to go
through the theme (a `ThemeExtension<AppPalette>` resolved by `Theme.of(context)`), which touches
every widget that paints a colour. That migration is its own ADR and its own PR.

### 6. Contrast — measured

Produced by `fvm dart run tool/measure_contrast.dart` and pasted unedited. Text needs 4.5:1
(WCAG 1.4.3); input boundaries and focus indicators need 3:1 (1.4.11). **Every text pair passes, in
both sets, and so does every control edge.** The only failures left are values that were rejected.

#### Light — text pairs the brief lists

| Pair | Colours | Ratio | Verdict |
|---|---|---|---|
| textPrimary on background | `#1E1F1C` on `#F6F2EA` | 14.83:1 | pass (≥ 4.5) |
| textPrimary on surface | `#1E1F1C` on `#FFFFFF` | 16.56:1 | pass (≥ 4.5) |
| textSecondary on background | `#55584F` on `#F6F2EA` | 6.50:1 | pass (≥ 4.5) |
| textSecondary on surface | `#55584F` on `#FFFFFF` | 7.25:1 | pass (≥ 4.5) |
| onPrimary on primary | `#FFFFFF` on `#A8471F` | 5.86:1 | pass (≥ 4.5) |
| onPrimary on primaryDark (hover) | `#FFFFFF` on `#8C3A18` | 7.68:1 | pass (≥ 4.5) |
| white on info (San Blas) | `#FFFFFF` on `#1F4E8C` | 8.31:1 | pass (≥ 4.5) |
| info on infoSurface | `#1F4E8C` on `#E3EEF8` | 7.07:1 | pass (≥ 4.5) |
| corn on bar (shortcut keys) | `#F6C453` on `#1E1F1C` | 10.20:1 | pass (≥ 4.5) |
| textPrimary on corn (Heredado) | `#1E1F1C` on `#F6C453` | 10.20:1 | pass (≥ 4.5) |
| success on successSurface | `#2F6B3F` on `#E5F0E6` | 5.44:1 | pass (≥ 4.5) |
| warning on warningSurface | `#7A4F00` on `#FDF1DF` | 6.39:1 | pass (≥ 4.5) |
| danger on dangerSurface | `#8A1C2B` on `#FBE9EA` | 7.87:1 | pass (≥ 4.5) |
| onDanger on danger (negative stock) | `#FFFFFF` on `#8A1C2B` | 9.20:1 | pass (≥ 4.5) |

#### Light — pairs this PR derives or the theme now draws

| Pair | Colours | Ratio | Verdict |
|---|---|---|---|
| textMuted on background | `#6A6C63` on `#F6F2EA` | 4.78:1 | pass (≥ 4.5) |
| textMuted on surface | `#6A6C63` on `#FFFFFF` | 5.33:1 | pass (≥ 4.5) |
| textMuted on surfaceMuted | `#6A6C63` on `#FBF9F5` | 5.07:1 | pass (≥ 4.5) |
| inactive (= n600) on surface | `#55584F` on `#FFFFFF` | 7.25:1 | pass (≥ 4.5) |
| textPrimary on surfaceMuted | `#1E1F1C` on `#FBF9F5` | 15.75:1 | pass (≥ 4.5) |
| textPrimary on selectedSurface | `#1E1F1C` on `#E3EEF8` | 14.08:1 | pass (≥ 4.5) |
| primary on primaryLight | `#A8471F` on `#F7E7DF` | 4.87:1 | pass (≥ 4.5) |
| link on surface | `#1F4E8C` on `#FFFFFF` | 8.31:1 | pass (≥ 4.5) |
| link on background | `#1F4E8C` on `#F6F2EA` | 7.44:1 | pass (≥ 4.5) |
| linkHover on surface | `#163A6A` on `#FFFFFF` | 11.37:1 | pass (≥ 4.5) |
| warning on surface | `#7A4F00` on `#FFFFFF` | 7.13:1 | pass (≥ 4.5) |
| chilled on chilledSurface (pill) | `#1F4E8C` on `#E3EEF8` | 7.07:1 | pass (≥ 4.5) |
| returnable on returnableSurface (pill) | `#2F6B3F` on `#E5F0E6` | 5.44:1 | pass (≥ 4.5) |
| onDefaultBadge on defaultBadge (pill) | `#F6F2EA` on `#1E1F1C` | 14.83:1 | pass (≥ 4.5) |
| inactive/neutral chip label on its 10% tint | `#55584F` on `#EEEEED` | 6.25:1 | pass (≥ 4.5) |
| focus border vs surface (non-text) | `#1F4E8C` on `#FFFFFF` | 8.31:1 | pass (≥ 3.0) |
| borderStrong vs surface (non-text) | `#948B7A` on `#FFFFFF` | 3.37:1 | pass (≥ 3.0) |
| borderStrong vs background (non-text) | `#948B7A` on `#F6F2EA` | 3.02:1 | pass (≥ 3.0) |
| borderStrong vs surfaceMuted (non-text) | `#948B7A` on `#FBF9F5` | 3.20:1 | pass (≥ 3.0) |
| textDisabled (= n400) on surface — exempt, WCAG 1.4.3 | `#948B7A` on `#FFFFFF` | 3.37:1 | pass (≥ 0.0) |

#### Light — in the design, not tokens in this PR

| Pair | Colours | Ratio | Verdict |
|---|---|---|---|
| onBar on bar | `#F6F2EA` on `#1E1F1C` | 14.83:1 | pass (≥ 4.5) |
| onBarMuted on bar | `#CFC8BA` on `#1E1F1C` | 9.96:1 | pass (≥ 4.5) |
| textPrimary on selected row #F3F7FC | `#1E1F1C` on `#F3F7FC` | 15.40:1 | pass (≥ 4.5) |
| textPrimary on tip box | `#1E1F1C` on `#FFF6DB` | 15.35:1 | pass (≥ 4.5) |
| "caja abierta" dot on bar (non-text) | `#6FBF7E` on `#1E1F1C` | 7.44:1 | pass (≥ 3.0) |

#### Light — rejected values, kept so the rejection stays measured

| Pair | Colours | Ratio | Verdict |
|---|---|---|---|
| design input border #D3CABA vs surface (non-text) | `#D3CABA` on `#FFFFFF` | 1.62:1 | **FAIL** (≥ 3.0) |
| nearest shade on white, #9D9483, vs background (non-text) | `#9D9483` on `#F6F2EA` | 2.69:1 | **FAIL** (≥ 3.0) |
| design warningBorder vs warningSurface (non-text, Phase 2) | `#E8C27A` on `#FDF1DF` | 1.51:1 | **FAIL** (≥ 3.0) |

The design's input border, `#D3CABA`, failed 1.4.11 (the previous palette's `#DDE1E8` was worse, at
1.31:1). On review the owner chose to darken it (review decision 1). `#9D9483`, the closest shade
that passes on white, fails on cal, where most of the forms sit. `#948B7A` passes on all three
surfaces, so `n400` took that value and `borderStrong` points at it. The warning border has no token
and no Phase 1 consumer. It is recorded so the Phase 2 cash-close banner does not adopt it
unmeasured.

#### Night — planned, not implemented

| Pair | Colours | Ratio | Verdict |
|---|---|---|---|
| textPrimary on background | `#F2EDE3` on `#141512` | 15.71:1 | pass (≥ 4.5) |
| textPrimary on surface | `#F2EDE3` on `#1E1F1B` | 14.21:1 | pass (≥ 4.5) |
| textSecondary on background | `#BDB6A8` on `#141512` | 9.09:1 | pass (≥ 4.5) |
| textSecondary on surface | `#BDB6A8` on `#1E1F1B` | 8.22:1 | pass (≥ 4.5) |
| textMuted on surface | `#A39D90` on `#1E1F1B` | 6.14:1 | pass (≥ 4.5) |
| textMuted on surfaceMuted | `#A39D90` on `#262722` | 5.58:1 | pass (≥ 4.5) |
| onPrimary on primary | `#FFFFFF` on `#B85023` | 4.99:1 | pass (≥ 4.5) |
| primary vs background (non-text) | `#B85023` on `#141512` | 3.67:1 | pass (≥ 3.0) |
| info on background | `#8DB4EA` on `#141512` | 8.60:1 | pass (≥ 4.5) |
| info on infoSurface | `#8DB4EA` on `#1A2940` | 6.86:1 | pass (≥ 4.5) |
| background on info (chilled pill) | `#141512` on `#8DB4EA` | 8.60:1 | pass (≥ 4.5) |
| corn on background | `#F6C453` on `#141512` | 11.29:1 | pass (≥ 4.5) |
| background on corn (Heredado) | `#141512` on `#F6C453` | 11.29:1 | pass (≥ 4.5) |
| success on successSurface | `#8CC79A` on `#1B2E21` | 7.37:1 | pass (≥ 4.5) |
| warning on warningSurface | `#F2C46D` on `#33270F` | 8.97:1 | pass (≥ 4.5) |
| danger on dangerSurface | `#F2949C` on `#3B1A1F` | 7.01:1 | pass (≥ 4.5) |
| onDanger on danger solid (negative stock) | `#FFFFFF` on `#9E2333` | 7.66:1 | pass (≥ 4.5) |
| focus vs surface (non-text) | `#8DB4EA` on `#1E1F1B` | 7.77:1 | pass (≥ 3.0) |

### 7. The persistent top bar is Phase 2's shell

> **Built 2026-12-10 (§10, ADR-0013):** the bar's text is `n0` and `n100` and the cash state is
> words or a corn chip, not a dot. The table below is kept as what the design first specified.

The design draws a dark bar (`#1E1F1C`) with the wordmark, section tabs, the cash-session status and
the user. That bar is the persistent layout of ADR-0013 rule 2, a `StatefulShellRoute`, and it
arrives with the sale screen in Phase 2, together with the user chip ADR-0036 needs. Until then the
`AppBar` stays on `surface` with the tocapu stripe under it. Its colours are specified here so the
shell does not improvise them:

| Role | Value |
|---|---|
| bar | `#1E1F1C` (= `n900`) |
| text on bar | `#F6F2EA` (= `n50`) |
| muted text on bar | `#CFC8BA` |
| "caja abierta" dot | `#6FBF7E` |
| shortcut keys | `corn` |

### 8. Where the design and the token table disagree

Reported, not silently resolved. Each item is either settled by the owner's review of PR #3
(2026-12-09, "review decision N") or deferred with a reason.

1. **Selected rows.** The design paints selected rows `#F3F7FC`; the token table says
   `selectedSurface = infoSurface` (`#E3EEF8`). Both pass with ink on top (14.08 and 15.40:1), but
   `#F3F7FC` is barely distinguishable from white on a budget panel. **Settled (review decision 2):
   `#E3EEF8` stays.**
2. **Input border contrast.** The design's `#D3CABA` fails 1.4.11 (§6). **Settled (review
   decision 1): darkened to `#948B7A`**, via `n400`.
3. **Radii.** The design uses 6, 8, 10, 12, 14, 16, 18 and 999 px (12 and 14 most often, for cards and
   buttons). The tokens are 4/8/12. **Deferred to Phase 2 (review decision 3).**
4. **Scanner field.** Quick add and bulk load draw the code field at 17 px in a 48 px box with a 2 px
   blue border. The app uses `input` (15 px) at the theme's height. **Deferred to Phase 2 (review
   decision 3).**
5. **Page title size.** Six screens use 26 px; quick add uses 24. `pageTitle` is 26, so quick add's
   title is 2 px larger than drawn. The catalog's stock figure, drawn at 24/800 in a stat panel, was
   rendered as `quantity` (14/600). **Resolved by ADR-0038:** the detail pane's `StatTile` uses a new
   `statFigure` role at 24/800.
6. **Top bar.** Dark in the design, light here (§7). **Deferred to the Phase 2 shell (review
   decision 4).**
7. **Row divider.** The design draws row dividers in `#EDE6DA` (115 uses) and card borders in
   `#E4DDD0`; ADR-0010 had `divider == border`. They are now `n100` and `n200`.
8. **The stripe's cal segment.** The design draws the stripe under a dark bar, where cal reads as a
   light tile. Under this PR's light `AppBar` it nearly disappears, so the stripe reads as dashes.
   It resolves itself when the Phase 2 shell brings the dark bar (§7).
9. **Packaging list in the product form.** The design shows "Base" as an ink pill and "Por defecto"
   as a dot in its own column; the form listed both as plain text in a subtitle. **Resolved by
   ADR-0038:** the form now draws the design's packagings table.

### 9. Widgets that did not pick up the look

ADR-0010's API is meant to make a palette change reach every screen by itself. These widgets did not
follow, and each one is an ADR-0010 violation fixed in this PR, not a new design:

| Widget | What it did | Fix |
|---|---|---|
| `CatalogProductCard` | returnable chip neutral grey; chillable tinted `info`; highlight in `primary` | `returnable`, `chilled` on their surfaces; highlight in `focus`. The card itself was then replaced by ADR-0038's table |
| `PackagingRow` | "Por defecto" tinted `primary`; chilled tinted `info` | `defaultBadge` pill; `chilled` on `chilledSurface`. Renamed `PackagingCard` and its pills moved into the `PackagingChips` molecule (PR #3 review S7) |
| `QuickAddForm` | "Heredado" tinted `info` | `inheritedBadge` (corn) |
| `StockBadge` | one tinted chip for every non-healthy state | the four states of rule 4 |
| `ProductFormPage` | "Guardar" was a `TextButton`, so it became link blue | `FilledButton` (teja) |
| Theme: `Switch` | Material default, `colorScheme.primary`: teja when on | `focus` when on, `borderStrong` when off |
| Theme: text caret | Material default, `colorScheme.primary`: teja | `focus`; selection on `selectedSurface` |

The last three were found only by running the app (2026-12-09 walkthrough on Windows). Not one of
them breaks the greps of ADR-0010 rule 5: each used a token, just the one that matched a hue rather
than a meaning.

### 10. Amendment 2026-12-10 — the sale screen and the persistent shell

Added when the sale screen took the design canvas's proposal (board T, "Tokens nuevos") and the
shell of §7 was built. ADR-0037 is amended, not superseded: everything above stands except where
this section says it changed.

**Two new values.**

| Token | Value | Use |
|---|---|---|
| `AppTextStyles.figureXL` | Archivo 48/800, tabular figures | The total to charge and the change due, the two figures read from across the counter. It replaces the 44 (`totalDisplay`) and 64 (`changeDisplay`) of §4, which were never added. |
| `AppColors.scrim` | `#1E1F1C` at 48 % (`0x7A1E1F1C`) | Behind every dialog, set once as the theme's `barrierColor`. It never carries text. |

**New roles.** No new hex: each names a combination of existing tokens, so a widget reaches for the
role instead of re-deriving it.

| Role | Made of | Where |
|---|---|---|
| `textOnDark` (`AppColors.textOnDark`) | `n100` on `n900` | Labels on the dark total and change blocks, the inactive tabs, the role in the user chip. |
| `selectionOutline` | `info` 2 px around the row, a 4 px `info` bar at its left, on `n0` | The selected cart line. **It replaces `selectedSurface` in the cart**, because `selectedSurface` = `infoSurface` = the chilled chip's background: a selected chilled line would hide its own chip. `selectedSurface` stays right for the name results, which carry no chilled chip. |
| `keycap` | `badge` 11/700, `n900` on `surfaceMuted`, `n400` 1 px edge, `radiusSm`, 20 px tall | A key drawn on screen. Variants: on teja (`n0` text, `primaryLight` edge, no fill) inside the confirming button; on dark (`n0` text, `n400` edge). The dark variant is specified and measured but has no consumer yet (ADR-0034): it is built when a key first sits on a dark block. |
| `returnablePip` | 12 px circle: filled `success` = brought back; a 2 px `success` ring on `n0` = deposit charged | The empties of a cart line and of the F4 dialog. |
| tab bar | `n900`, 56 px; brand 17/800 `n0` +0.55 tracking (`AppTextStyles.brand`); tabs 15 px (`AppTextStyles.tab`), inactive `n100` w500, open `n0` w700 over a 4 px `corn` line | The shell (§7, ADR-0013). Corn is a fill, never text. |
| cash state on the bar | today: "Caja abierta · hoy" in `n100` 13/400; otherwise a `corn` chip with `n900` 11/700 text, `radiusSm` | "Sin caja abierta", "Caja de ayer", or "Caja del 7 dic." when it is older than yesterday. |

**§3 changed: where the stripe is drawn.** The tocapu stripe is no longer the `AppBar`'s shape
border. It is `TocapuStripe` (`lib/core/design_system/widgets/`), drawn once by the shell under the
dark bar, 6 px (`AppSpacing.tocapuStripeHeight`), same colours and same rhythm. A sub-screen's
white `AppBar` now ends in a plain `divider` line. It is still the only decoration.

**§7 changed: the bar as built.** The proposal draws the bar's text in `n0` and `n100`, not the
`#F6F2EA` and `#CFC8BA` §7 listed, and it has no "caja abierta" dot: the state is words, and a corn
chip when something needs doing. Both values of §7 stay in the "in the design, not tokens" table
below, measured, as the record of what was replaced.

**Measured** with `fvm dart run tool/measure_contrast.dart`, pasted unedited:

#### Light — the sale screen and the shell (2026-12-10 amendment)

| Pair | Colours | Ratio | Verdict |
|---|---|---|---|
| figureXL: n0 on n900 (total, change on dark) | `#FFFFFF` on `#1E1F1C` | 16.56:1 | pass (≥ 4.5) |
| figureXL: n900 on successSurface (change after a sale) | `#1E1F1C` on `#E5F0E6` | 14.15:1 | pass (≥ 4.5) |
| textOnDark: n100 on n900 (labels on dark, tabs) | `#EDE6DA` on `#1E1F1C` | 13.35:1 | pass (≥ 4.5) |
| brand and open tab: n0 on n900 | `#FFFFFF` on `#1E1F1C` | 16.56:1 | pass (≥ 4.5) |
| corn chip: n900 on corn (Sin caja abierta) | `#1E1F1C` on `#F6C453` | 10.20:1 | pass (≥ 4.5) |
| tab underline: corn vs n900 (non-text) | `#F6C453` on `#1E1F1C` | 10.20:1 | pass (≥ 3.0) |
| user chip edge: n400 vs n900 (non-text) | `#948B7A` on `#1E1F1C` | 4.92:1 | pass (≥ 3.0) |
| keycap: n900 on surfaceMuted | `#1E1F1C` on `#FBF9F5` | 15.75:1 | pass (≥ 4.5) |
| keycap edge: n400 vs surfaceMuted (non-text) | `#948B7A` on `#FBF9F5` | 3.20:1 | pass (≥ 3.0) |
| keycap on teja: n0 on primary | `#FFFFFF` on `#A8471F` | 5.86:1 | pass (≥ 4.5) |
| keycap on teja edge: primaryLight vs primary (non-text) | `#F7E7DF` on `#A8471F` | 4.87:1 | pass (≥ 3.0) |
| keycap on dark: n0 on n900 | `#FFFFFF` on `#1E1F1C` | 16.56:1 | pass (≥ 4.5) |
| keycap on dark edge: n400 vs n900 (non-text) | `#948B7A` on `#1E1F1C` | 4.92:1 | pass (≥ 3.0) |
| returnablePip: success vs n0 (non-text) | `#2F6B3F` on `#FFFFFF` | 6.37:1 | pass (≥ 3.0) |
| returnablePip: success vs successSurface (non-text) | `#2F6B3F` on `#E5F0E6` | 5.44:1 | pass (≥ 3.0) |
| selectionOutline: info vs n0 (non-text) | `#1F4E8C` on `#FFFFFF` | 8.31:1 | pass (≥ 3.0) |
| disabled Cobrar: n600 on n100 | `#55584F` on `#EDE6DA` | 5.85:1 | pass (≥ 4.5) |
| hint row: textMuted on background | `#6A6C63` on `#F6F2EA` | 4.78:1 | pass (≥ 4.5) |
| scrim: n900 at 48% over background, vs background (non-text) | `#8E8D87` on `#F6F2EA` | 2.98:1 | pass (≥ 0.0) |


## Alternatives considered

- **Keep ADR-0010's values and only swap `primary` to teja.** The smallest diff. Rejected: teja on a
  cool blue-grey ramp reads as an error colour. The design's greys are warm because the primary is;
  changing one without the other gives a screen that looks broken.
- **Fetch Archivo at runtime with `google_fonts`.** One line in `pubspec.yaml`, no assets. Rejected:
  the PC is offline (CLAUDE.md, "100% offline"), so the first launch would render in the fallback
  font, and the package's cache cannot be pre-seeded by the installer without the same assets anyway.
- **Ship the night theme now, behind a toggle.** The values are measured. Rejected for this PR: it
  needs every widget to stop reading `AppColors` statics (§5), which is a refactor of the design
  system's API, not a change of values, and it deserves its own review.
- **Supersede ADR-0010 instead of amending it.** Rejected: everything ADR-0010 decided (names, const
  widgets, the bans, the measured rationale) still holds. Superseding it would make the next reader
  look for the API in a document that only changes colours.
- **Add every design size as a role** (16, 17, 18, 19, 22, 24, 44, 64). Rejected under ADR-0034: most
  have no Phase 1 consumer.

## Consequences

### Positive

- The app looks like a shop in Cusco without a single folklore cliché, and the identity lives in
  `AppColors`, `AppTextStyles` and one `ShapeBorder`, not in any screen.
- Every text pair is measured by a script in the repo. A future token change re-runs it; a ratio in
  this ADR is never typed by hand.
- `inactive` was failing contrast (2.57:1) and `warning` as text was at 4.24:1. Both are fixed as a
  side effect.
- Cold, returnable, inherited and stock states now have semantic tokens, so Phase 2's cart and ticket
  inherit the same meanings instead of re-choosing colours.
- The night set is decided before anyone asks for it under time pressure.

### Negative and accepted costs

- **The bundle grows by five font files** (924 KB). Accepted: it is a desktop installer.
- **Control edges are darker than the design draws them** (`#948B7A` instead of `#D3CABA`), so
  every form reads a little heavier than the canvas. That is the price of passing WCAG 1.4.11,
  chosen by the owner (review decision 1).
- **The night set is a promise with a migration attached** (§5). Until it ships, the values here are
  only as good as the script that measured them.
- **Design/token mismatches are deferred, not erased** (§8). Radii, the scanner field and the dark
  bar wait for Phase 2; the layouts are ADR-0038's.
- The ban greps of ADR-0010 rule 5 still run only in `/review-architecture`, not in CI (ADR-0019
  point 2 is not built). This ADR adds tokens and does not change that.
