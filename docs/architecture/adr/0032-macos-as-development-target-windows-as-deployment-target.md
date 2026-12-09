# ADR-0032: macOS as development target, Windows as deployment target

Status: Superseded by ADR-0035
Date: 2026-08-15

## Context

The system is deployed on a single Windows PC at the store (ADR-0031). Development, however,
happens on macOS: that is the machine the developer has, and access to the store's PC is limited
and occasional (`01-vision-and-scope.md`, constraints).

Two of the project's decisions depend on hardware that only exists on Windows: ESC/POS printing via
win32 FFI (ADR-0028) and the cash drawer pulse that rides on it (BR-94). A third, the installer,
only exists on Windows (ADR-0031).

That leaves a choice about what the repository versions and what it guarantees. Scaffolding both
platforms is not the interesting part — deciding which one is allowed to break is.

## Decision

Version exactly two platforms, with different and explicit roles:

1. **Windows is the deployment target.** The release build, the installer and the artifact handed to
   the store are Windows-only. It is verified continuously by the CI workflow in
   `.github/workflows/windows.yml`, which builds `--release` on `windows-latest` and publishes the
   result as a downloadable artifact.
2. **macOS is the development target, and it must work at all times.** `flutter run -d macos` is
   expected to launch on any commit. If it stops launching, that is a **defect**, filed and fixed,
   not a limitation to be documented and lived with.
3. **Every Windows-specific component lives behind a domain contract with a fake.** The
   implementation is selected in the DI container by `Platform.isWindows`; nothing in `domain/`,
   `presentation/` or the use cases knows which one it got (ADR-0028).
4. `ios/`, `android/`, `linux/` and `web/` are not versioned. They are regenerated with
   `flutter create --platforms=<x> .` if a later phase requires one.

Rule 2 is the load-bearing one. Rule 3 is what makes it achievable, and rule 2 is what stops rule 3
from quietly decaying: if macOS is allowed to break, the fakes stop being exercised, and the
abstraction that was supposed to make the system testable becomes ceremony.

## Alternatives considered

**Version Windows only, and develop inside a VM or on the store's PC.**
Rejected on the project's own constraints. Access to the store's PC is limited and part-time
(`01-vision-and-scope.md`), and a Windows VM on the development machine makes the edit-run cycle
slow enough that it stops being used. The deeper problem is that it removes all pressure to keep the
peripherals behind contracts: if the real printer is always one keystroke away, nobody writes the
fake, and then nothing is testable in CI either.

**Version all six platforms, as `flutter create` leaves them.**
Rejected: 94 files of scaffolding for platforms with no target, no tests and no intent. They were
removed before the first commit. The cost is not disk space, it is that a repository claiming six
platforms is making a promise it has no way to keep.

**Make macOS a best-effort target — "it usually runs".**
Rejected, and this is the alternative worth arguing against explicitly, because it is what happens
by default. A best-effort development platform degrades within weeks: someone adds a direct win32
call on the critical path, macOS stops launching, and the fix is deferred because the deployment
target still works. From that point the fakes are dead code, the test suite cannot cover the sale
flow end to end, and ADR-0017 rule 6 (mandatory hardware fakes) becomes unenforceable. Making it a
defect is what keeps the seam alive.

## Consequences

### Positive

- The full sale flow is developable and testable without Windows, without a printer and without a
  scanner — which is what ADR-0017 rule 6 already required, now with a platform that enforces it.
- The peripheral abstraction of ADR-0028 stays honest: it is exercised on every run, not only in
  tests.
- CI proves continuously that the deployment target still compiles, and leaves a downloadable binary
  so a store visit does not require compiling there.
- Two platforms in the repository is an accurate statement of intent, which the previous six were
  not.

### Negative and accepted costs

Five things **cannot be verified on macOS**, and each one has to be checked on Windows before
handover:

- **The win32 FFI datasource.** `OpenPrinter` / `StartDocPrinter` / `WritePrinter` and the handle
  lifecycle (ADR-0028) do not exist on macOS. The fake proves the bytes are correct; it proves
  nothing about the spooler accepting them.
- **Physical printing.** Whether the printer speaks ESC/POS or TSPL, code-page handling for accents
  and `ñ`, paper cut, 48-column alignment on the real 80 mm roll. The open risk in
  `docs/hardware/escpos-printer.md` cannot be closed from macOS.
- **The cash drawer.** The RJ11 pulse (BR-94) needs the printer that carries it. There is nothing to
  fake against except our own assumption.
- **Inno Setup packaging** (ADR-0031), the installer, SmartScreen behavior on first run, and the
  data folder path resolving to `Documents\LicoreriaSystem\`.
- **Windows window behavior**: sizing, resize handling, DPI scaling and keyboard focus interaction
  with the HID scanner, which behaves like a keyboard (ADR-0013 rule 6).

The mitigation is not a claim that these do not matter — they are the riskiest parts of the system.
It is that they are **few, enumerated and concentrated** in Phase 2 and Phase 3, where a physical
session with the hardware is already planned (`docs/plan/roadmap.md`). Everything else is verifiable
on the machine where the work happens.

Second cost: two platforms means two build configurations to keep alive, and a macOS-only bug is
possible that Windows never sees. Accepted as cheaper than the alternative.
