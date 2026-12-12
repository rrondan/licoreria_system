# ADR-0035: Develop and deploy on Windows, keep macOS compiling in CI

Status: Accepted; workflow triggers (rule 2) refined by ADR-0040
Date: 2026-12-08
Supersedes: ADR-0032

## Context

ADR-0032 made macOS the development target because, when the project was created, a Mac was the
only machine at hand; Windows was reachable only through CI and occasional store visits. It made
macOS a hard requirement — "must run at all times" — and argued, correctly, that the requirement is
what keeps every Windows-specific component behind a domain contract with a fake (ADR-0028).

That premise changed on 2026-12-08. The developer now works on a Windows machine, and the first
session there showed what ADR-0032 had listed as its main cost: two real widget defects in the
Phase 1 screens (W1, W3 in `docs/plan/status.md`) went unnoticed through a full suite of BLoC tests
and a passing macOS launch check, because nobody had driven the screens on the platform that ships.
They surfaced within minutes of running the app on Windows.

The Mac is still available, but as a machine to switch on for a specific check, not as the place
the work happens. And the remaining risks ADR-0032 enumerated as "cannot be verified on macOS" —
win32 printing, the physical printer, the cash drawer, Inno Setup, window and focus behaviour with
the HID scanner — are all Windows-side. Developing on Windows puts the work next to them.

## Decision

1. **Windows is both the development and the deployment target.** Day-to-day work, manual
   walkthroughs and the final acceptance tests before each handover run on Windows. The existing
   `.github/workflows/windows.yml` (analyze, test, release build, artifact) is unchanged.
2. **macOS stays versioned and must keep compiling, verified by CI rather than by a person.** A
   second workflow, `.github/workflows/macos.yml`, runs codegen and `flutter build macos --debug` on
   `macos-latest` on every push. A red macOS build is a defect to fix, the same as in ADR-0032 — what
   changes is who notices: the pipeline, not a developer who may not have touched the Mac in weeks.
   Launching on macOS is checked by hand only when a change could plausibly affect it (a new plugin,
   a native dependency, anything under `macos/`), with the developer's Mac.
3. **Every Windows-specific component still lives behind a domain contract with a fake**, selected
   in the DI container by `Platform.isWindows` (ADR-0028, unchanged). The reason shifts but does not
   weaken: the fakes are what let `flutter test` cover the sale flow in CI without a printer, and
   what keeps the macOS build in rule 2 from being forced into a stub of the whole app.
4. `ios/`, `android/`, `linux/` and `web/` remain unversioned, as in ADR-0032 rule 4.

## Alternatives considered

**Keep ADR-0032 as written: macOS is the development target, Windows is verified by CI.**
Rejected on evidence. The development platform no longer matches the decision, so the rule would
be checked from a machine nobody works on — precisely the gap ADR-0032 was written to prevent,
mirrored. And the 2026-12-08 walkthrough is direct proof that "CI compiles Windows" is not the same
as "someone has used it on Windows": CI compiled a router with no back button without complaint.

**Drop macOS entirely: version Windows only.**
Rejected because it costs almost nothing to keep and removes the last thing that would notice a
direct win32 call leaking past its contract. Without a second platform building, `Platform.isWindows`
branches stop being exercised on their other side, and ADR-0028's seam decays the way ADR-0032
predicted for a best-effort platform. A CI job is cheap insurance; removing `macos/` later is one
commit if it ever proves otherwise.

**Keep macOS as best effort, with no CI job — "check it when the Mac is on".**
Rejected for the reason ADR-0032 gave against best effort, which still holds: a platform nobody
checks degrades silently, and the fix gets deferred because the shipping target still works. Moving
the check into CI is what makes "secondary" sustainable rather than a slow way of saying "dropped."

## Consequences

### Positive

- Development happens on the machine and OS the store uses: screens are seen the way the
  shopkeeper will see them, and the Phase 2–3 hardware work (printer, drawer, installer, scanner
  focus) is done next to the hardware's operating system.
- The macOS guarantee survives without depending on anyone switching the Mac on.
- ADR-0028's contracts keep two consumers: the test suite and the macOS build.

### Negative and accepted costs

- **A second CI workflow**, on `macos-latest`. The repository is public, so the minutes are free
  today; if that changes, this job is the first thing to make manual-trigger only.
- **The macOS job proves compilation, not launch.** A runtime-only failure on macOS — a bad DI graph
  only taken on that platform, a path resolving differently — is caught only by the manual launch in
  rule 2. Accepted: the same failure on Windows is caught by daily use, and macOS is no longer where
  the app runs for real.
- **Developer tooling on Windows** has to be set up: FVM with the pinned Flutter, Visual Studio 2022
  with the C++ desktop workload, and `fvm.bat` on `PATH`. Documented in `docs/plan/status.md`.
- The historical records written under ADR-0032 — the macOS canonical check in `status.md`, Phase 0's
  exit criterion in `roadmap.md` — stay as written. They describe what was true and verified then.
