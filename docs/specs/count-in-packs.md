# Spec: count in packs and loose units

- **Status:** approved by Richard Rondán on 2026-12-29
- **Rules:** BR-65, BR-01, BR-03, BR-23, BR-60, BR-62, BR-110, BR-113,
  BR-119; INV-02, INV-03, INV-18, INV-19; flow F8 "Stocktake"
  (`docs/product/03-operational-flows.md`); ADR-0022, ADR-0024, ADR-0039
- **Read first:** `CLAUDE.md`, `REVIEW.md`, F8 "Stocktake", `docs/qa/stocktake.md`, ADR-0039

## Problem

"Contar" only takes base units. The shopkeeper counts closed packs on the shelf and has to multiply by hand: 20 boxes
of 20 and 7 loose ones are typed as 407. A purchase already takes packs and multiplies; the count does not. Asked by
the owner at the first installation (2026-12-29, issue #108).

What it builds on:

- `lib/features/catalog/presentation/widgets/organisms/stocktake_dialog.dart`: one field, "Unidades contadas", and
  `onSubmit(int countedUnits)`. `catalog_page.dart` (`_count`) opens it with a `ProductWithPackagings`, which already
  brings the product's packagings, by factor.
- `RecordStocktakeUseCase` and `CatalogLocalDataSource.recordStocktake` take a total in base units. **They do not
  change, and there is no migration.**

## Requirements

A **countable pack** is a packaging of the product that is active, has a factor above 1, and whose type is not
`sale`: the ones a purchase offers, less the loose unit.

| # | Requirement | Rule | Checked by |
|---|---|---|---|
| R1 | For a product with no countable pack, "Contar" is as today: one field, "Unidades contadas", with the same texts, errors and keys, and no total. | BR-65 | the existing tests of `stocktake_dialog_test.dart`, with their assertions unchanged |
| R2 | For a product with countable packs, the dialog has one field per countable pack, from the largest factor to the smallest, and last "Unidades sueltas". Each pack's field is labelled "{packaging} ({factor} u.)", as the purchase's picker, the factor written with `Money.formatQuantity`. A name too long for the field (up to 60 characters, BR-119) may end in "…", but "({factor} u.)" is always read. All start empty, and the keyboard starts on the first. | BR-65, *P2* | widget test |
| R3 | A packaging of type `sale` ("Solo venta") or an inactive one has no field. | *P3* | unit test, widget test |
| R4 | Every field takes digits only, six at most (`TextLimits.wholeNumber`). | ADR-0039, BR-119 | widget test |
| R5 | The total is the sum of each pack's count × its factor, plus the loose units. An empty field counts as 0 when another one has a number. With a box of 20, 20 boxes and 7 loose are 407. | BR-01, *P4* | unit test, widget test |
| R6 | While at least one field has a number, the dialog says "Total: {count} unidades" under the fields. Under it, while the total is 99,999 or less, it says the difference with the stock, with today's texts. With every field empty, neither shows. | BR-65 | widget test |
| R7 | Saving with every field empty is refused, with its message under the first field, which takes the keyboard. The message goes as soon as any field has a number. To record that there is none, she types 0 in any field. | ADR-0039, *P4* | widget test |
| R8 | Saving a total over 99,999 is refused: nothing is handed over, and its message shows in one line above the buttons, because it belongs to no single field. It goes as soon as the total is 99,999 or less, or every field is empty. The limit is `RecordStocktakeUseCase.maxCountedUnits`. | BR-65, ADR-0039 rule 6 | widget test |
| R9 | For a product with countable packs, Enter (the numpad's too) in a pack's field moves the keyboard to the next field, and in "Unidades sueltas" saves. On "Cancelar" it cancels, and on "Guardar" it saves. With the keyboard on none of them, such as after a click on an empty part of the dialog, it does nothing. Tab follows the order of the fields. | *P4* | widget test |
| R10 | Saving hands over the total in base units, once. What is recorded does not change: one movement for the difference taken inside the transaction, with `packaging_id` and `packaging_quantity` NULL. Counting 20 and 7 leaves the stock at 407. The notice after it is today's. | BR-60, BR-65, INV-18, INV-19 | widget test; test against a real database, from the dialog's total to the stock |
| R11 | While it saves, the buttons are disabled and the dialog does not close. A refusal shows above the buttons and keeps every field as typed. This message and the one of R8 are in view when they appear, however many packs there are. | ADR-0039 | widget test |
| R12 | At 1366×768, with three countable packs, every field, the total, the difference and the buttons are read whole. With more, the content scrolls and the buttons stay in view. | ADR-0038 | widget test (at 1366×768), QA in the app |
| R13 | "Registrar salida" does not change: units only. | BR-62, *P5* | the existing tests |

### Text on screen

New, only for a product with countable packs. The rest of the dialog's texts are today's.

| Where | Text |
|---|---|
| A pack's field, label | {packaging} ({factor} u.) |
| Loose units, label | Unidades sueltas |
| Total | Total: {count} unidades |
| Every field empty | Escribe cuánto hay. Si no hay nada, escribe 0. |
| Total over the limit, above the buttons | El total pasa de 99,999 unidades. Revisa lo que escribiste. |

## Decisions

| # | Question | Decided | Why |
|---|---|---|---|
| P1 | What about a screen detail this spec does not decide (focus, a loading or error state, a heading, a label, a refresh, going back)? | It follows what a design draws; with no design, the closest screen of the app that has it. With none, the builder chooses. Every screen choice this spec does not decide is listed as an assumption, which the owner checks in the build report. Unless it changes what a user can do, the data or a business rule: that is a question for the owner. | The owner answers what changes what a user can do, the data or a business rule, not every detail |
| P2 | A product with several packs? | One field per pack, plus the loose units. | Boxes and six-packs on the same shelf are counted in one go; with a picker they would need a sum by hand. |
| P3 | Does a pack that is only sold, such as "3 cigarros", appear? | No: only the packs a purchase offers. | It is not how goods sit closed on the shelf, and "Tipo" already says it. |
| P4 | A field left empty, and Enter? | Empty counts as 0 if another has a number. Enter goes to the next field and saves on the last. | She does not type zeros, and Enter after the boxes does not save 400 without the 7 loose ones. |
| P5 | Does "Registrar salida" get the same? | No, not now. | What leaves is usually a few units. |

## Out of scope

- Packs in "Registrar salida" (*P5*).
- Keeping how many packs were counted: the movement stays in base units.
- Counting a whole category on one screen (F8's idea, ADR-0038).
- Counting the empties or the plastic crates a pack brings: each returnable is a product with its own count.

## Done when

1. Every requirement is met, and each one has a test that fails without it, or a QA case in
   `docs/qa/count-in-packs.md`.
2. The project's checks pass: those of `REVIEW.md`.
3. These documents say what changed:
   - `docs/domain/02-business-rules.md`, BR-65: the count can be typed in packs and loose units, which packs, and
     that what is recorded stays in base units.
   - `docs/domain/02-business-rules.md`, BR-62: an exit stays in units; its "as the count" covers the limit and the active
     product, not how the count is typed.
   - `docs/product/03-operational-flows.md`, F8 "Stocktake", step 2: the fields and the total.
   - `docs/product/02-glossary.md` and `docs/product/lexicon.md`: two terms. **Loose units**, `looseUnits`,
     *"unidades sueltas"*: the units of a count that are typed outside any pack. **Countable pack**, `countablePack`, *no
     shopkeeper-facing name*: as "Requirements" defines it.
   - `docs/manual/06-contar-el-stock.md`: the quote "Cuenta unidades, nunca jabas ni cajas", the steps and the
     problems section, with why a pack does not appear ("Solo venta" or inactive)
     and the two new messages. A new screenshot,
     `images/contar-en-empaques.png`; `contar-stock.png` stays, since its product has no pack.
   - `docs/manual/01-ingreso-de-mercaderia.md`: the line that sends to "Contar" to write how many units there are.
   - `docs/qa/user-manual.md`: a new task **ii**, after hh: as Dueña Demo, there are 14 six-packs and 3 loose cans of
     Cerveza Pilsen 355ml lata in the store; correct the stock. Its row: "Total: 87 unidades" and "Stock de Cerveza Pilsen
     355ml lata: 87 unidades.". The six-pack has its field because task a makes it "Compra y venta". Task d's row says that
     the dialog shows that field too.
   - `docs/plan/status.md`: the decisions above, dated.

## Notes for whoever builds it

- **Every pack of the demo data is "Solo venta"**: `_PackagingDefinition` in `demo_seed.dart` defaults to
  `PackagingType.sale`, and no pack overrides it. So the demo shows today's dialog everywhere. QA and the screenshot first
  change a pack to "Compra y venta" in the product form. Do not change the seed: `docs/qa/merchandise-intake.md` and
  task a of the manual's sheet rely on it.
- "{packaging} ({factor} u.)" exists in `purchases_strings.dart`, and features never import each other: add it to
  `CatalogStrings`.
- `ProductWithPackagings.packagings` brings inactive packagings too, by factor ascending. INV-03 only covers active
  ones, so filter before anything assumes that a factor is unique.
- The base packaging may have another name than "Unidad": the last field is always "Unidades sueltas".
- `DialogShortcuts` binds Enter to save for the whole dialog, and a click on an empty part leaves the focus on its scope,
  so Enter would save the boxes without the loose units. R9 binds it only where it says. A product with no countable
  pack keeps today's binding (R1).
- `Form` validates each field alone. R7's validator, on the first field, needs to know whether the others are empty, and
  typing in another field must clear it. R8 is checked on save, outside the validators.
- Today the refusal is the last child inside the scroll view, so it can be out of sight with many packs (R11).

## Changes
