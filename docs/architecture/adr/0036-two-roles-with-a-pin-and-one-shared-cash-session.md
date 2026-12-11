# ADR-0036: Model two user roles with a PIN, sharing one cash session

Status: Accepted
Date: 2026-12-09

## Context

The project was designed for **one user on one PC**. The shopkeeper was "not modelled: there is a
single user and no login" (glossary). An assistant who occasionally covers the counter was left as
an open question (business rules, undecided question 4; `status.md`, open question 2). The question
was flagged as one to settle before Phase 2, because it touches `cash_sessions`. Getting it wrong
later means a migration against a table that already holds real sessions.

The shopkeeper's side answered on 2026-12-09:

1. The assistant gets **a user of their own, with less power than the administrator**.
2. What the assistant must **not** do is **edit products and prices**, and **see reports and
   margins**. Voiding, withdrawals and closing the cash session were offered as restrictions and
   were **not** chosen.
3. Each person signs in with a **PIN**.
4. When the assistant serves, **the same cash session stays open**, and each sale records who made
   it. Option (b), a shift per person with its own count, was not chosen.

## Decision

1. **A `users` table with two roles**, `admin` and `assistant`, stored as `TEXT` with a `CHECK`.
   The shopkeeper is an `admin`, created by the first-run wizard. The schema lives in
   `docs/domain/01-data-model.md` and is added in Phase 2 through `/drift-migration`, before the
   first cash session the store ever opens.
2. **Permissions are a fixed list in code**, not a table. The assistant is denied:
   - the catalog editor (products, packagings, prices), except creating an unknown product
     mid-sale, which is marked pending review (BR-114);
   - reports, costs and margins;
   - purchases, unless the administrator types her PIN on the spot (BR-115). That per-action
     override is the one exception to "the role decides".

   The domain exposes this as a pure function of the role. The UI hides what the role cannot use
   (BR-113), and the use cases of all three areas (catalog editing, reports, purchases) check the
   role as well, so a stale route cannot bypass the UI. The purchase use case accepts the
   administrator's PIN as the one override (BR-115).
3. **Sign-in by a 4-digit PIN per user**, on start and on "Cambiar usuario". The PIN is stored as a
   salted hash with a per-user salt, in `users`, and never in `shared_preferences` (ADR-0021
   rule 5). The signed-in user is in-memory session state, held by a `core/` service, and it is
   lost when the app closes.
4. **One shared cash session**: BR-70 is unchanged and there are no shifts. Every sale, void and
   cash movement, and the opening and closing of the session, records the user who did it. There is
   one count at close.
5. **At least one active admin always exists**, enforced in code with a test, because it cannot be
   a constraint.

### Amendment 2026-12-10 — the assistant voids only their own sales

Point 2 of the context said voiding was offered as a restriction and not chosen. Asked again while
planning the sales list (the "day's list" of F7), the developer narrowed it: **the assistant voids
only a sale they recorded themselves**, still within the current session (BR-24); the administrator
voids any sale of the current session. Every sale already records its user (point 4), so the rule
needs no schema change. BR-110 carries it.

### Amendment 2026-12-11 — the receipt printer is the administrator's

Decision 2 gains a fourth area: **choosing the receipt printer and printing its test page** (F10, the
"Impresora" screen). It is a setting of the PC, like the users. `Permission.configurePrinter` hides
the menu entry and the screen (BR-113), and `SelectPrinterUseCase` and `PrintTestPageUseCase` check
it as well. BR-110 carries it.

## Alternatives considered

- **Keep a single user and add an "admin PIN" for protected screens.** It is simpler: no
  `users` table, and one PIN unlocks the catalog editor and reports. Rejected because the
  shopkeeper asked for the assistant to have *a user*, and because it cannot answer "who made this
  sale", which a shared drawer makes worth knowing.
- **A shift per person, each with its own count** (option b). Rejected by the shopkeeper. It also
  adds a hand-over count every time the assistant covers the counter, which works against the
  vision's "no unnecessary interruptions".
- **A permissions table (role × action).** Flexible, but there are two roles and two denied areas.
  The table would have to be seeded, migrated and synced, for a rule that fits in one `switch`.
  Rejected until a third role or a per-user exception actually appears.
- **Windows accounts as the sign-in.** Rejected: one PC with one Windows session at the counter,
  and switching Windows users mid-sale is not usable.

## Consequences

### Positive

- "Who sold this, who voided it, who took cash out" is answerable from day one of Phase 2,
  without a later migration on `sales` or `cash_sessions`.
- The two restricted areas are exactly the two where a mistake or curiosity costs the shopkeeper
  money or privacy: prices and margins.

### Negative and accepted costs

- **A 4-digit PIN is access control, not security.** Anyone holding the SQLite file can brute-force
  10,000 combinations. The threat it addresses is the assistant changing a price at the counter,
  not an attacker with the database. Accepted.
- **CLAUDE.md's "one user, one PC"** and the reasoning of ADR-0005 and ADR-0024 that leaned on it
  ("one user does not justify…") needed a wording update. Done 2026-12-09 (PR #2 review): they now
  say "one process" where they said "one user". Their decisions still hold: there is still one PC,
  one process, and one operation at a time.
- A forgotten admin PIN needs a recovery path. It was decided later the same day as a one-time
  recovery code (BR-116); the assistant's mid-sale product creation and the PIN-authorized
  purchase are BR-114 and BR-115. These were folded into this ADR before it was merged, so it
  is complete as it stands and nothing here amends an earlier version.
- The PIN hash and salt must be excluded from Phase 6 sync. The data model says so, so that the
  sync design does not have to rediscover it.
