# ADR-0031: Packaging with Inno Setup and data in a visible folder

Status: Accepted
Date: 2026-08-14

## Context

The system is installed and maintained by a non-technical person on a single PC, with no reliable
connection and nobody from support nearby. There is no precedent in the reference project: its CI
produced mobile packages and there was no `windows/` folder at all.

Two coupled decisions: how the application is distributed, and where the database file lives.

## Decision

**Packaging: Inno Setup.** It produces a single `.exe` installer, creates a shortcut and an
uninstall entry. Updates are manual: a new installer is brought over.

**Data: a visible folder.** `Documents\LicoreriaSystem\` via `getApplicationDocumentsDirectory()`,
with `licoreria.sqlite` and `backups\` inside it.

*Notes, 2026-12-14 (decided by the project owner with the plan of the installer):*

- *It installs **for one Windows user**, in `AppData\Local\Programs`, with no administrator password. The data is
  that user's too. With another Windows account the app is not there.*
- *It is called "Licorería": the trade name cannot be in a public repository.*
- *The version is `pubspec.yaml`'s: 0.9.x for the pilot, and 1.0.0 when Phase 3 ends. An older version never
  installs over a newer one, because the database may have been migrated already.*
- *It brings the Visual C++ runtime next to the executable. The app does not open without it, and a PC may lack it.*
- *The app runs **once at a time**. Two would share the database and each would send the same pending prints. The
  installer finds out that it is open in the same way, and asks to close it.*
- *The company and product names in `Runner.rc` are the folder of the preferences (ADR-0021). They do not change
  after the first installation.*
- *Nobody signs it, and it does not start with Windows.*

*Note, 2026-12-21 (decided by the project owner, spec business-reports): `reports\` joins `backups\` in the same
folder. It holds the CSV files of "Exportar CSV", and the first export creates it. Nothing deletes the old files, and
the factory reset leaves the folder, as it leaves `backups\`.*

## Alternatives considered

**MSIX.** It is the modern Windows format and supports updates. Rejected because installing outside
the Microsoft Store requires a code-signing certificate, which costs money and paperwork for zero
benefit in this context.

**A portable folder.** Zero installation. Rejected because the shopkeeper will move it somewhere
else, and an executable that "stopped working" with no explanation is the worst way to lose her
trust.

**Data in `AppData\Roaming`.** This is the correct choice by Windows convention. Rejected for a
practical reason that outweighs it: she will never find that folder to copy the database to a USB
stick, and the manual backup is the project's last safety net.

**Data in `Program Files`.** Rejected on write permissions.

## Consequences

### Positive
- The shopkeeper can copy her database to a USB stick without help.
- Standard install and uninstall, with no manual steps.
- Zero recurring cost.

### Negative and accepted costs
- Without code signing, SmartScreen will show a warning the first time. She has to be taught to get
  past it during installation, and it has to be documented: `docs/product/05-installing.md`. *Note, 2026-12-14:
  on Windows 11 with Smart App Control on there may be no way past it, so it is checked before the trip.*
- The data is exposed to accidental deletion by being in plain sight. The automatic backup
  mitigates that.
- No auto-update: every new version requires going there in person or guiding her by phone.
