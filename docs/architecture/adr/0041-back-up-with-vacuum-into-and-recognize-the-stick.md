# ADR-0041: Back up with `VACUUM INTO`, check each copy, and recognize the stick by its folder

Status: Accepted
Date: 2026-12-13
Accepted: 2026-12-13, by the project owner, with the plan of the backup.

> **Scope.** How a copy is made, checked, kept and taken to a USB stick. When it is made and who sees it are
> business rules (BR-123 to BR-126). ADR-0031 already decided where the copies are, and ADR-0025 the copies
> taken before a migration, which do not change.

## Context

The database is one file on one PC, with no server behind it. If the disk fails, everything is lost: the
sales, the stock and who owes what. `roadmap.md` asks for a copy less than 24 hours old.

Three facts shape the answer:

- **The app has the database open all day**, in a background isolate. A file copied in the middle of a write
  can hold half of it.
- **Nobody looks at a copy until it is needed.** A bad one, or copies that stopped weeks ago, are found on
  the worst day.
- **A copy on the same disk does not survive the disk.** Only the one on a stick does, and that depends on a
  person.

Measured on 2026-12-13 on the development PC, with a 27 MB database: `VACUUM INTO` takes 120 ms, and
`PRAGMA quick_check` on the copy 114 ms. A year of sales is estimated at 100 to 150 MB.

## Decision

1. **The copy is made by SQLite, with `VACUUM INTO`**, on the app's own connection. It is one whole state of
   the database: it waits for a transaction to end, and keeps `user_version`, so a copy opens and migrates
   like the original.
2. **It is written under another name, checked, and only then takes its place.** `copying.tmp` goes through
   `PRAGMA quick_check` in an isolate, and is renamed to `licoreria-YYYY-MM-DD.sqlite`, the business day. The
   copy on the stick goes through the same steps. A file with the right name is always whole. **The copy to the
   stick runs whole in an isolate, and writes the file itself instead of calling `File.copy`.** Tried with a
   real stick, creating the folder froze the app for ten seconds, and on Windows `File.copy` writes first under
   a name of its own, which a stick pulled out too soon would keep for good.
3. **Only files with that exact name are counted and deleted**, past the last 14. The `pre-v…` copies of
   ADR-0025 and anything else in the folder are not touched. *Note, 2026-12-13 (audit of PR #27): a copy dated
   after today is set apart (BR-123), here and on the stick. With the clock behind, the new copy was the oldest
   by name and was deleted at once; with the clock right again after being ahead, the old copy with the later
   date was taken for the newest. Today is the business day, and the newest is the one with the latest name up
   to it.*
4. **A stick is recognized by its folder**, `LicoreriaSystem\backups`. Nothing about it is stored on the PC.
   The date of the last copy to a stick is stored, as an app preference: the stick is not there to be asked.
   *Note, 2026-12-13 (second audit of PR #27): why the last one failed is stored next to it, until one works. It
   keeps the notice after a restart, and tells that the copy has to be tried again (BR-124).*
5. **The sticks are listed behind a contract with a simulator** (ADR-0028). On Windows, the drives that
   `GetDriveType` calls removable. Anywhere else, and **in the demo build**, the folder
   `Documents\LicoreriaSystem\usb-simulado`: a demo run with the store's stick connected cannot write
   fictional data over the real copies.
6. **The copy is the plain file**, neither compressed nor encrypted.
7. **Putting a copy back is done by hand**, following `docs/product/04-restoring-a-backup.md`. A test puts a
   copy in the place of the database, opens it and compares every row of every table.

## Alternatives considered

**Copying the file.** It needs nothing from SQLite. Rejected: with the app open, the copy can be half
written, and it would be found out when restoring.

**SQLite's online backup API.** Also safe. Rejected: it needs its own handle to a database that drift opens
and owns in another isolate, for the same result.

**Recognizing the stick by its serial number.** It tells two sticks apart for certain. Rejected: it has to be
stored on the PC, so it is lost with it, and a replaced stick has to be registered. The folder answers the
question that matters: whether copies go there.

**Listing external hard disks too.** Windows reports them as fixed, the same as the PC's own disks, so a
second internal partition would be offered as a "USB". Rejected: it would give a false sense of safety.

**Encrypting the copy.** It protects the customers' data if the stick is lost. Rejected for now: whoever
restores it needs the key, and a key lost with the PC makes the copy useless, which is what it is for. The
screen says to keep the stick somewhere safe.

**A restore button.** Rejected for now: it replaces every sale with older ones, and it would be used on the
worst day by someone in a hurry. The button may come later.

## Consequences

### Positive

- Copies do not depend on anyone remembering, except for connecting the stick, and the bar says so after a
  week.
- A failed or damaged copy never replaces a good one.
- A copy is an ordinary database: it can be opened with any SQLite tool.

### Negative and accepted costs

- **Two weeks of copies take about 2 GB** after a year of sales. The stick needs that much free. After the clock
  was wrong there can be up to 14 more for a while, until their dates arrive.
- Whoever finds the stick can read it.
- The PC and the stick can be lost together, if the stick stays plugged in. The screen says when it can be
  taken out.
- **On a PC set up again from zero, the store's stick is recognized too.** The new copies go next to the old
  ones, replace the one of the same day, and after 14 days the old ones are gone. A copy is put back
  **before** using the app on the new PC; the guide says so.
- `sqlite3`, until now an indirect dependency of drift, is declared in `pubspec.yaml`, because the check opens
  the copy with it. It is the same version; `sqlite3_flutter_libs` is still not used.
- What a real stick does can only be checked by hand, with one connected. Both problems in point 2 were found
  that way on 2026-12-13, with every test passing.
