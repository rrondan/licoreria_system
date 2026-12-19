# ADR-0042: Save a packaging's active flag with the product form

Status: Accepted
Date: 2026-12-19
Accepted: 2026-12-19, by the project owner, before the commits that answer the audit of PR #46 were pushed.
Supersedes: ADR-0038, §5 item 10. The rest of ADR-0038 stays accepted.

## Context

ADR-0038 §5 item 10 put activating and deactivating a packaging in a "Presentación activa" switch inside the
packaging's dialog, and decided when it takes effect: "applied when the dialog is saved, not on the form's Guardar,
as the row icon was: the repository owns the INV-01 promotion it can trigger". Setting the default packaging aside
has to make another active one the default, and only the repository knew which.

Every other field of "Editar producto" waits for «Guardar», so that one switch had a rule of its own, and it did not
show. Writing the manual's chapter on the catalog found what that costs (D45.3, 2026-12-18):

- She switches a packaging off, changes her mind and leaves without «Guardar». Every change is dropped except that
  one: the packaging is no longer offered in the sale, and its default may have moved to another.
- A question before leaving («¿Salir sin guardar? Se pierden los cambios de este producto.») would not be true while
  one change is already stored.

The owner decided on 2026-12-18 that the flag moves into the draft, before the app is installed at the store.
`docs/plan/status.md` recorded it (D45.3 and D46.2), but item 10 still said the opposite, which the audit of PR #46
found. The same audit found two things the old rule had been covering, both fixed in that pull request: rules 4 and 5
below.

## Decision

1. **What stays of item 10.** The packaging rows have no buttons: the whole row opens the dialog, with a hover state
   and a chevron. An inactive packaging is muted, with an "Inactiva" pill. Activating and deactivating is the
   "Presentación activa" switch in the dialog, locked on for the base packaging (INV-02).
2. **The switch is drafted, like every other field.** «Guardar presentación» puts it in the form's draft. Nothing is
   stored until the form's «Guardar», in one transaction (ADR-0024). Leaving with the back arrow, or closing the
   program, asks first if something changed.
3. **The INV-01 promotion is one rule in the domain, not a query of the repository.**
   `PackagingDefaultRule.successor` names the active packaging of smallest factor. The form reads it against its
   draft, so the table shows the new default before she saves. `CatalogLocalDataSource.setPackagingActive` reads it
   against the rows. `SaveProductUseCase` still refuses a draft without exactly one active default.
4. **`saveProduct` frees before it takes.** The rows are written one by one, and the partial unique indexes of the
   default (INV-01) and of the factor (INV-03) are checked on each. Before writing them, in the same transaction, it
   clears the default and the active flag of the stored packagings the draft leaves without them.
5. **The draft follows the store where she has not changed it.** The form stays open in its tab while a sale is made,
   and quick add can reactivate one of its packagings there. A packaging she has not touched takes its stored row. One
   she has touched stays hers, except for an active flag she did not switch.

## Alternatives considered

- **Keep item 10, and say in the question that the switch is already stored.** Rejected by the owner on 2026-12-18:
  the form would keep two rules for when a change is saved, and the question would have to explain the exception to
  someone who is trying to leave.
- **Undo the switch when she leaves without saving.** Between the dialog and leaving, the sale would already see the
  packaging off, and a power cut would leave it so. Undoing would also have to put back the default it moved.
- **Draft the flag, and promote the default inside `saveProduct`.** The draft would reach «Guardar» with no default,
  which the use case refuses (INV-01), so the check would have to be loosened. She would also see the new default only
  after saving.
- **Draft the flag, and make her pick the new default.** One more question for a choice that already has an answer:
  the packaging with the fewest units.
- **A dated amendment of ADR-0038 instead of this ADR.** Rejected by the owner on 2026-12-19. It is the decision that
  changes, not a detail, and both `REVIEW.md` and this folder's `README.md` ask for a new ADR then.

## Consequences

### Positive

- One rule for the whole form: nothing is stored before «Guardar», and the question before leaving is true.
- The new default is seen before it is saved, and the promotion is written once, in `domain/`, with its own tests.
- Switching a packaging off and giving its factor to another is one edit and one save.

### Negative and accepted costs

- **The form has to merge what is stored with what she typed** (rule 5), which the immediate write did not need. The
  bloc tests pin it.
- **A field added to the catalog's writes outside this form needs a look at rule 5.** Today only the active flag is
  written from elsewhere, by quick add. Another one would be undone by «Guardar» on a packaging she has touched.
- **`setPackagingActive` can still move a default, and nothing in the app asks it to**: quick add only reactivates.
  Recorded as debt in `docs/plan/status.md` (D48).
- **Two ways out still do not ask**: "Cambiar usuario", and tapping the open «Catálogo» tab again (D47).
  *Note, 2026-12-19: both ask since D47 was closed, and so do the user menu's screens, the copies' warning, and closing
  the program with the packaging dialog open. The decision does not change.*
