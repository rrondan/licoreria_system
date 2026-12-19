# ADR-0038: Lay out the Phase 1 screens for 1366×768, following the design canvas

Status: Accepted; §5 item 10 superseded by ADR-0042
Date: 2026-12-09
Accepted: 2026-12-09, when PR #3 was approved and merged into `main` (`2b91f0a`). Proposed until then.

> **Scope.** Where things sit on the five Phase 1 screens (catalog, product form, quick add, bulk
> load, categories) and the layout tokens that place them. Colours and type are ADR-0037's. The
> shell of Phase 2 (dark bar, tabs, shortcut footer) is not part of this decision.

## Context

ADR-0037 changed the palette and the type, and deliberately left the layouts alone. The owner's
review of the first screenshots (2026-12-09) liked the colours and rejected the rest: the screens
looked **too large, with too many gaps**, and the design canvas
([Licorería Cusco — rediseño del POS](https://claude.ai/artifact/KyfviVHW5hwWYf7WB7A3Ng#page-dcb81aee8d83))
had already solved that. The link is private and holds seed data only (see ADR-0037's note on
it). "What the artifact proposes is the path we have to follow."

The measurement behind the complaint:

- The catalog was a column of cards, one per product, each listing its packagings. At the store
  PC's height a card took about 180 px, so **three or four products** were visible out of 50–70.
  The canvas draws the same catalog as a table with **twelve** rows and the packagings of one
  product in a side pane.
- The forms were single columns capped at 480 px, centred in 1,300 px of empty cal.
- Every way out of the catalog (categories, bulk load, new product) was an unlabelled icon.

The owner fixed the target the same day: **1366×768**, the store PC's screen, and the work goes in
the same PR as ADR-0037.

## Decision

### 1. One target size, fixed widths

The screens are laid out for **1366×768**. Every width that places a pane is a token in
`AppSpacing`, taken from the canvas at that size:

| Token | Value | Consumer |
|---|---|---|
| `detailPaneWidth` | 400 | catalog detail pane, bulk load's session list |
| `formColumnWidth` | 360 | product form's left column |
| `quickAddPanelWidth` / `quickAddAsideWidth` | 680 / 300 | quick add |
| `narrowPageWidth` | 760 | categories |
| `tableRowHeight` | 40 | catalog table rows |
| `formRowHeight` | 48 | rows that hold buttons: packagings table, session list |
| `listItemHeight` | 60 | category rows |
| `numericColumnWidth` | 112 | stock, price, surcharge, "por defecto" |
| `statusColumnWidth` | 132 | stock state pill, packaging type |
| `compactColumnWidth` | 80 | factor |
| `barcodeColumnWidth` | 140 | barcode |
| `chevronColumnWidth` | 48 | a clickable row's trailing chevron |
| `cellPadding` | 12 horizontal | every table cell |

The layouts also needed four tokens outside `AppSpacing`, each with a consumer:

| Token | Value | Consumer |
|---|---|---|
| `AppTextStyles.columnHeader` | 11/700, 0.55 letter-spacing, `textSecondary` | table headers |
| `AppTextStyles.statFigure` | 24/800, tabular | `StatTile`, the pane's stock figures |
| `AppTextStyles.priceLarge` | 17/800, tabular | a packaging card's price |
| `AppColors.filterSelected` / `onFilterSelected` | `n900` / `n50` | the lit filter chip |

They are **fixed sizes, not percentages**. On a larger monitor the panes keep their shape and the
extra room stays empty, rather than stretching a name field across 2,500 px. Below 1366 nothing is
promised; the store has one PC.

### 2. The five screens

- **Catalog — master and detail.** Search, filter chips and a dense table on the left; the selected
  product in a 400 px pane on the right. The table has one 40 px row per product (name, category,
  stock, state pill, unit price, attribute pills). The pane has the category, the name, the pills,
  two stat tiles (stock and minimum, in units) and the packagings as cards. Editar and Desactivar
  sit at the bottom of the pane, always in the same place. The bar holds the three ways out as
  labelled buttons.
- **Filter chips, one at a time.** "Todas", one per category, then "Por reponer" (BR-64, now
  `Product.needsRestock`) and "Inactivos". A chip row reads as "show me this"; two lit at once would
  need a second sentence to say whether they combine. The count on each chip is the catalog's, not
  the search's. The search term always applies on top.

  > **Amended 2026-12-14:** "Por revisar" sits between "Por reponer" and "Inactivos": the active
  > products pending review (BR-114), in the neutral style.
  > The catalog keeps its view across the product form: after saving or going back, the filter and the search
  > text stay. A saved product still in view stays selected; when it leaves the list, the first one left is
  > selected. A barcode lookup still goes back to "Todas". The selection follows what the pane shows: a product
  > that a save or a deactivation takes out of view is no longer the selected one.

  > **Amended 2026-12-14:** the bottom of the pane also holds "Contar", between "Editar" and "Desactivar", for
  > the administrator and on an active product only (BR-65, BR-113). It opens the stocktake of that one
  > product; F8's screen of a whole category, one field per product, is not built.

  > **Amended 2026-12-17:** the bottom of the pane has two rows. Above, "Contar" and "Registrar salida", outlined
  > and of the same width, for the administrator and on an active product only (BR-62, BR-65, BR-113). Below,
  > "Editar", filled and wide, and "Desactivar"; an inactive product has only this row, with "Reactivar". Four
  > buttons do not fit whole in one row of the 400 px pane. "Registrar salida" opens the stock exit of that one
  > product. The assistant sees none of them.
- **Product form — two columns.** The product's own fields in a 360 px panel; on the right, the
  packagings as a table (name with a "Base" pill, factor, barcode, price, chilled surcharge, type,
  a default dot, a chevron; the whole row opens the packaging's dialog), and an "Envases que
  incluye" section showing each packaging's returnable links as green chips, each with an "Agregar
  envase" button that opens that packaging's dialog.
- **Quick add — panel and aside.** A 680 px panel and a 300 px help aside, centred. Categories are
  buttons (`ChoiceButton`), all in view, one click each. Price, "Permite frío" and the surcharge
  share one row because they are one decision. Cancelar sits beside Guardar.
- **Bulk load — entry and session.** The same form on the left under "Producto N"; on the right a
  400 px list of what the session has added, newest first, with "Deshacer último" above it and the
  newest row marked "Último". `QuickAddReady.sessionAdded` carries the list.
- **Categories — one narrow column.** Creating is a field at the top and renaming turns the row into
  a field; no dialogs over the list being edited. Each row shows how many products it holds
  (`CategoryManagementBloc` now also watches the catalog).

### 3. The keyboard path stays on the search field

The scanner types into the catalog's search field, so the table is driven **from** it: ↑ and ↓
move the selected row, and Enter on an empty field opens the selected product. Enter with text keeps
its old meaning, an exact barcode lookup (BR-92), and a found product is selected. A click selects
on the pointer press, outside the gesture arena, so the double click that opens the editor does not
hold every single click for the double-click timeout.

### 4. Tests render at the target size

The catalog page and product form tests set the test view to 1366×768. A layout that overflows at
the store's size fails a test, which is the cheapest guard a layout can have.

### 5. Where the screens deviate from the canvas

Reported, not silently resolved. Items 1–3 were deferred by the owner's review of ADR-0037; items
10 and 11 the owner decided on seeing the running screen; the rest are this ADR's choices.

1. **Dark top bar and shortcut footer.** Phase 2's shell (ADR-0037 §7, review decision 4).
2. **Radii and the 48 px scanner field.** Phase 2 (ADR-0037 review decision 3).
3. **Selected row colour.** `infoSurface`, not the canvas's `#F3F7FC` (ADR-0037 review decision 2).
4. **No "Incluye envases…" line in the catalog pane, and no "Lleva envase" attribute in the table.**
   Both need each product's returnable links, which the catalog stream does not carry; adding them
   is a join on every emission for a line of text. The links are shown in the product form, one
   click away. The table's "Envase" pill keeps its meaning: the product *is* an envase.
5. **No "Desactivar" in the product form's bar.** Deactivating lives in the catalog pane, one
   place for one action; the form edits.
6. **Quick add has no "Venta en espera" card, and its button says "Guardar".** Both describe the
   sale screen, which is Phase 2. "Guardar y agregar a la venta" with no sale would be a false
   promise.
7. **The session list scrolls** instead of the canvas's "y N más". A list she can scroll is more
   useful than a count she cannot open.
8. **Field labels float inside the outline** (Material's outlined field) instead of sitting above
   it, as the canvas draws them. That is a theme change, not a layout one, and it would touch every
   form at once.
9. **Long table headers wrap** ("CÓDIGO DE BARRAS", "RECARGO FRÍO") in the product form. The
   canvas fits them by letting the table size its own columns; fixed widths are what keep the name
   column usable at 1366.
10. **Packaging rows have no buttons; the whole row opens the dialog.** Decided by the owner on
    2026-12-09, after seeing the screen. The canvas's per-row "Editar" was a small target, and it
    jumped sideways on every row that also had a deactivate icon. The row now has a hover state and a
    chevron, an inactive packaging is muted with an "Inactiva" pill, and activating or deactivating
    is a "Presentación activa" switch in the dialog, locked on for the base packaging (INV-02). That
    switch is applied when the dialog is saved, not on the form's Guardar, as the row icon was:
    the repository owns the INV-01 promotion it can trigger.

    > **Superseded 2026-12-19 by ADR-0042:** the switch is drafted, and saved with the form's Guardar.
11. **"Es un envase" carries a help line** — "Solo para botellas o jabas vacías que se cobran como
    depósito." Decided by the owner on 2026-12-09: the switch alone reads as "comes in a returnable
    bottle", which would flag the beer instead of the bottle (BR-30).

## Alternatives considered

- **Keep the cards and make them denser.** Smaller padding and one-line packagings would fit six or
  seven products, not twelve, and the packagings of every product would still be on screen at once,
  which is the noise the pane removes.
- **Responsive breakpoints or percentage widths.** Rejected: there is one screen size to serve, and
  percentages are how a name field ends up 1,800 px wide on the developer's monitor. Fixed panes
  look the same everywhere the store will ever see them.
- **Material's `DataTable`.** Its rows are at least 48 px, its header scrolls away with the rows,
  and selecting a row by keyboard from another widget is not something it supports. Two small
  private row widgets sharing one column layout are less code than bending it.
- **A separate ADR and PR for the layouts.** The owner asked for them in PR #3. The decision is
  still separate (this ADR) so ADR-0037 stays about values.

## Consequences

### Positive

- The catalog shows twelve products instead of three or four, and the product she is looking at
  is one row plus a pane, not a scroll.
- Every way out of the catalog is a labelled button.
- The search field is the whole keyboard interface of the catalog: scanning, filtering, choosing
  and opening without the mouse.
- Overflow at the store's size is a test failure, not a walkthrough finding.

### Negative and accepted costs

- **Fixed widths do not adapt.** A smaller screen than 1366 will clip or scroll; a much larger one
  leaves cal on both sides. Accepted for a one-PC store.
- **Two streams per screen** where there was one (the catalog now watches the categories, the
  categories screen watches the catalog). Both are already deduplicated (ADR-0033).
- **The deviations in §5 are real differences** from the canvas the owner approved, each with its
  reason. Items 4 and 6 come back when the data or the sale screen exists.
