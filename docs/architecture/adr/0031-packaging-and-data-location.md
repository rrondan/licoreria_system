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
  past it during installation, and it has to be documented.
- The data is exposed to accidental deletion by being in plain sight. The automatic backup
  mitigates that.
- No auto-update: every new version requires going there in person or guiding her by phone.
