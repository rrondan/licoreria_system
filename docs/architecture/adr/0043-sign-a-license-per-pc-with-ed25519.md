# ADR-0043: Sign a license per PC with Ed25519

Status: Proposed
Date: 2026-12-25
Exit condition: `Accepted` once the project owner accepts it, before the pull request of issue #93 is merged.

> **Scope.** How a license is written, checked and kept, how a PC is told from another, and how a clock set back is
> noticed. What the license allows each day, and what stops without it, is a business rule (BR-128).

## Context

Anyone with the installer can use the app in another store. The owner decided on 2026-12-23 that selling needs a
license that only the developer can issue, for one PC and until a date (issue #93).

Four facts shape the answer:

- **There is no internet** at the counter, so nothing can be asked to a server.
- **The source is public.** Any secret in it, or in the installer, can be read.
- **The vision says that the system must never prevent a sale.** A license does exactly that, so a store with a paid
  one must not be stopped by a mistake of the app.
- **The PC's clock is the only one there is**, and anyone can change it.

## Decision

1. **The exception to the vision.** With no license, or after its grace, the app refuses a sale and the money of a
   "Salida externa", and nothing else. The owner accepted this on 2026-12-23. The check is in the two use cases that
   record them, behind the contract `Licensing` in `lib/core/license/`.
2. **A license is one line of text**: `LIC1:<payload>:<signature>`. The payload is the Base64 of a JSON object with the
   PC's code, the moment it was issued and the last day covered. The signature is the Base64 of the Ed25519 signature
   of `LIC1:<payload>`, as it is in the text. The text travels in a message or in a file on a USB stick, and is pasted.
3. **Ed25519, from the package `cryptography`**, pinned to 2.9.0. It is pure Dart and adds only itself. `crypto`,
   already in use, has no public key signatures. The app carries only public keys, and a license signed by **any** of
   them is good. The private key is on the developer's PC, made by `tool/license.dart`, which never prints it and
   refuses a folder inside a repository. The tool and the app share the code that writes and reads a license.
4. **The PC's code comes from Windows' `MachineGuid`**: the first 80 bits of a SHA-256 of it, as `ABCD-EFGH-JKLM-NPQR`,
   with no letters or digits that look alike. The identifier is never shown or logged. It is read behind a contract
   (ADR-0028); off Windows the code is fixed, only for development.
5. **It is kept in a file of its own**, `license.txt`, in the folder of the PC's settings
   (`%APPDATA%\LicoreriaSystem\LicoreriaSystem`). It is written under another name and then renamed, so a failed write
   leaves the old one whole. An update, uninstalling, the factory reset and a restored backup do not touch that folder.
   The backup carries no license.
6. **The clock.** The file also keeps the last day left behind, and up to two later days on which the app was used. When
   a third one is used, the earliest is left behind. Before the last day left behind, the clock is behind and the app
   does not sell. Days are business days (ADR-0030).
   - A clock that jumps ahead by mistake leaves nothing behind when it is corrected within two used days. It sells again
     within a minute.
   - A clock set back, or lost with the PC's battery, stops the sale until the date is right. She can correct it
     herself, and those sales would have gone to the wrong day.
7. **When something fails, it leans towards selling.** If the file cannot be read, the last status known since the app
   opened stays. If the days cannot be written, the failure is logged and the status is the same.
8. **Only a build that is not a release build can go without it**: the demo needs no license there, and the code and the
   key can be given at compile time for the tests. A release build ignores all that, and the installer packs only a
   release build.
9. **A key lost or copied.**
   - *Lost:* a new pair. The next version carries **both** public keys, so the licenses already loaded keep working. New
     ones work only from that version on.
   - *Copied by someone:* a new pair. The next version carries **only** the new public key. Every PC needs that version
     and a new license, and until it updates it accepts the forged ones too.

## Alternatives considered

**A secret shared by the app and the tool (HMAC).** `crypto` already has it, with no new package. Rejected: the source
is public, and whoever reads the secret can issue licenses.

**Activation over the internet.** It would tell the time and could take a license back. Rejected: the app needs no
internet, and there is no server.

**The motherboard's identifier.** It would survive reinstalling Windows. Rejected: some cheap PCs have it empty or
repeated, and two stores would share a code. `MachineGuid` is always there and is simple to read. After Windows is
reinstalled, the developer issues a license for the new code with the same last day.

**`shared_preferences`.** The app's settings are already there. Rejected: on Windows it swallows a write that fails and
keeps the value in memory, so the license would look loaded until the next start. It also rewrites its one file in
place.

**A table in the database.** Rejected: restoring an older backup, or the factory reset, would lose the license, and it
would travel to another PC, where it is not good.

**Refusing any date before the last one seen.** It is simpler than noting days. Rejected: one day with the clock at 2030
by mistake would stop a store with a paid license for good.

**Not looking at the clock.** Rejected by the owner: setting it back would make a license last longer.

## Consequences

### Positive

- Nobody can issue a license without the private key, although everything else is public.
- It works with no internet, and a renewal is a message with a text to paste.
- Losing the key does not stop the stores that are selling.

### Negative and accepted costs

- **The clock is not proof against someone who insists.** Not prevented: setting it back again every single day, by the
  one or two days that are tolerated; or deleting the file by hand and setting the clock to the day of an old license.
  Both take work every day or knowledge of the file, and the first leaves every sale on one day in the reports.
- **A clock that was ahead for three used days or more, and is then corrected, needs a new license** with the same last
  day.
- **Someone who builds the app from its source can take the check out.** Accepted by the owner on 2026-12-23.
- **A disk cloned to another PC takes its code along**, and the license works on both.
- **A license cannot be taken back** before its last day.
- **A PC installed before this version stops selling when it is updated**, until a license is loaded. The guide says so
  (`docs/product/05-installing.md`).
- **The names in `Runner.rc` are the folder of the license.** Changing them loses it on every PC that updates.
- The developer has one more secret to keep, with a copy in a second place.
