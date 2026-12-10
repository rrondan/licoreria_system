# ADR-0039: Validate forms per field, on Save, then live while she fixes them

Status: Accepted
Date: 2026-12-10
Accepted: 2026-12-10, when PR #6 (the cash session) was approved and merged into `main` (`073a138`).
Proposed until then, with that exit condition. The forms of Phase 1 and of the users slice follow
in their own pull request; that migration is D9 in `docs/plan/status.md`, and it did not hold this
ADR back. D9 was closed on 2026-12-10 on `forms/adr-0039-migration`: since then every form of the
app follows this ADR.

> **Scope.** How every form of the app checks what was typed and shows what is wrong: where the
> message goes, when it appears, when it goes away, and what the Save button does. Business
> warnings that she may confirm (BR-77) and errors that belong to no field are covered only to say
> where they go.

## Context

Every form written up to Phase 2 checked its fields the same way, by copying, never by decision:

- the check ran only when she pressed Save;
- it stopped at the **first** failure;
- the one message went in a line **at the end** of the form, under the last field;
- the Save button was always enabled, except while saving.

The developer's manual walkthrough of the cash slice on 2026-12-10 found the cost. In the
withdrawal dialog an amount of 0 and an empty reason produced "El monto tiene que ser mayor que
cero" **under the reason**, and the reason's own message appeared only after the amount was fixed
and Save was pressed again. Three problems follow from the pattern, not from that dialog:

1. **The message is far from its field.** She has to read it and work out which field it means. For
   a shopkeeper who is not at ease with computers that is the most expensive step.
2. **The errors come one at a time.** Two mistakes cost two presses of Save.
3. **Nothing says it is fixed.** The message stays after the correction until the next press.

The theme already defined a red `errorBorder` for inputs. No field used it.

The audience sets the constraints: one user who is not technical, short forms (two to four fields),
a 1366×768 screen, and a keyboard-first counter where Enter saves.

## Decision

1. **The message goes under its field**, through the field's own `errorText`, with the red border
   (`errorBorder`, and `focusedErrorBorder` when the field has the keyboard). Messages wrap up to
   three lines; they are never cut.
2. **Nothing is red before the first press of Save.** Typing, leaving a field or clicking around
   shows no error.
3. **Save checks every field at once.** All the errors appear together, and the keyboard moves to
   the first field that failed.
4. **After that, a field that showed an error is checked again as she types**, and its message
   disappears the moment the value is right. **Amended 2026-12-10 (PR #8 review, S8):** this said
   "a field that never failed stays quiet until the next Save". That is not what
   `onUserInteractionIfError` does: while any error is on screen, every keystroke re-checks the
   whole form, so a field that passed shows its error at once if she breaks it. That is accepted.
   Every field was already checked on Save, so nothing turns red that she has not seen checked, and
   matching the old wording would need a custom mode for no gain to her. Once the last error is
   fixed, the form goes quiet again until the next Save.
5. **The Save button stays enabled.** It is disabled only while saving.
6. **An error that belongs to no field** — "Ya hay una caja abierta", a failure to write — goes in
   one line above the buttons, as before.
7. **A warning she may confirm is not a field error.** BR-77 keeps its own message above the
   buttons and its "Retirar igual" button.
8. **The field validators reuse the use cases' rules** (`CashInputRules`, `UserInputRules`), so a
   limit is written once. The use case checks again, because a caller may skip the form.

How it is written in Flutter:

- the fields go in a `Form` with `autovalidateMode: AutovalidateMode.onUserInteractionIfError`, and
  each input is a `TextFormField` (or an atom built on one) with a `validator`;
- Save calls `validateAndFocusFirstError()`, the `FormState` extension in
  `lib/core/design_system/forms/validated_submit.dart`, and goes on only when it returns `true`.

## Alternatives considered

**Keep the single message at the end (the existing pattern).** Rejected: it is the cause of the
three problems above, and the walkthrough showed them on the first try.

**Disable Save until every field is valid, and show errors as she types.** Common on the web, and a
reasonable choice for an expert audience. Rejected for this one: a grey button does not say what is
missing. She would click, nothing would happen, and nothing would tell her why. An enabled button
that answers with the exact field to fix teaches the form. It also makes her see red while she is
still typing the first digit, which reads as "I did something wrong" before she has.

**Validate each field when she leaves it (`onUnfocus`).** Rejected: with two or three fields she
clicks into the second one just to look, and the first turns red before she has finished with the
form. The gain over checking on Save is small in forms this short.

**A form-state library (`flutter_form_builder`, `reactive_forms`).** Rejected: Flutter's own `Form`
already has every behaviour above. A dependency to wrap it adds an API to learn and to keep up to
date, for forms of two to four fields.

## Consequences

### Positive

- She sees every problem with one press, each next to the field that has it, and sees it go away as
  she fixes it.
- One rule for every form, written down: a new form has nothing to decide.
- The existing `errorBorder` token is finally used, and `focusedErrorBorder` joins it.

### Negative and accepted costs

- ~~The forms of Phase 1 (quick add, product form, packaging, categories) and of the users slice
  (first administrator, PIN dialog, PIN recovery) still use the old pattern until their own pull
  request. Until then the app has two behaviours.~~ **Resolved 2026-12-10 (D9, PR #8):** every
  form follows this ADR.
- Forms whose fields are checked in the BLoC (quick add, the first administrator) need their
  validators in the widget as well. The use case keeps its checks, so a rule is checked twice; the
  rule itself is written once (decision 8).
- `validateAndFocusFirstError` finds the field's text input by walking its element subtree. That
  relies on a `TextFormField` building one `EditableText`, which is how Flutter builds it; its test
  fails if that ever changes. A field with no text input (quick add's category buttons, a
  `FormField` of choices) gets the keyboard on its first focusable control instead (added
  2026-12-10, PR #8 review, S7).
