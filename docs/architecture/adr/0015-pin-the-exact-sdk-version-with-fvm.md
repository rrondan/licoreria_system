# ADR-0015: Pin the exact Flutter SDK version with FVM

Status: Accepted
Date: 2026-08-12

## Context

The project depends on codegen (`freezed`, `drift_dev`, `injectable`) and will compile for Windows.
Both are sensitive to the SDK version: a Dart version change can alter generator output, and a
Flutter change can affect the native Windows build or the behavior of FFI plugins.

On top of that, the artifact gets installed on a client's PC. We need to be able to reproduce
**exactly** the binary that was delivered, in order to diagnose a problem months later.

The reference project uses FVM, which is correct, but makes a mistake that nullifies the benefit: it
pins `"stable"` in its configuration, which is a **channel**, not a version. Two machines running
`fvm install` on different dates get different SDKs, and its CI does the same by cloning the
channel's branch. The reproducibility FVM promises is not being obtained.

## Decision

Use FVM with an **exact, explicit version**.

1. `.fvmrc` pins a concrete version (for example `"3.35.4"`), **never** a channel (`stable`, `beta`,
   `master`).
2. All Flutter/Dart commands run with the `fvm` prefix. Never bare `flutter`.
3. CI uses **the same version** as `.fvmrc`, reading it from the file instead of cloning a channel.
4. `pubspec.yaml`'s `environment.sdk` declares the compatible Dart range, consistent with the pinned
   Flutter version.
5. Updating the SDK is a **deliberate change**: `.fvmrc` is modified, the code is regenerated, the
   full suite is run and the Windows build is verified. It is not a side effect of somebody
   reinstalling.
6. The SDK version used to compile each delivered release is recorded (in the tag or in the release
   notes), so the binary can be reproduced.

## Alternatives considered

**Using the system's global Flutter, with no FVM.**
Rejected because the version then depends on when each machine last ran `flutter upgrade`. With
codegen this shows up as spurious diffs in generated files (or, worse, generation that fails on one
machine only) and, with FFI and the Windows build, as non-reproducible compilation failures.

**Pinning the `stable` channel with FVM** (what the reference project does).
Explicitly rejected because it is the illusion of reproducibility: you pay FVM's overhead without
getting its benefit. That project demonstrates it by making the same mistake in three places at once
— both FVM configuration files and CI — and it is an easy mistake to make because it *looks* like a
pin.

**A Docker container with the SDK preinstalled.**
Rejected for local development because the target is compiling for **Windows**, and the native
Windows build is not comfortably done in a Linux container; it also complicates working with the
printer and the scanner, which are physical. It remains valid for CI if isolating the environment is
ever wanted, but it does not substitute for pinning the version: a container with an unpinned
version has the same problem.

## Consequences

### Positive

- Codegen produces the same output on every machine and in CI.
- A binary delivered to the client is reproducible months later (rule 6).
- Updating the SDK becomes a controlled, verifiable event rather than a source of intermittent
  failures.
- CI and local development use exactly the same SDK, eliminating the "works on my machine" class of
  bug.

### Negative and accepted costs

- **Debt accumulates**: staying on an old version complicates adopting new dependencies and security
  fixes. It requires a periodic, deliberate update policy.
- Every developer downloads one SDK per project: disk space and time the first time.
- FVM is a third-party tool, one more thing to install on a new machine.
- Rule 5 makes updating expensive (regenerate + full suite + verify the Windows build), which in
  practice discourages updating. That is the price of stability.
- An exact pin can become incompatible with a new dependency and force an unplanned update.

## Empirical evidence

From the audited codebase:

**The convention adopted there, which is kept**
- FVM in use, with the rule documented explicitly: *always* prefix with `fvm`, never invoke bare
  `flutter`. Its local hooks respect it via a configuration option.
- The Dart range declared in `pubspec.yaml`, consistent with rule 4.
- Helper scripts and startup instructions use the prefix consistently.

**The defect that is corrected**
- **The declared version is `"stable"`: a channel, not a version**, and it is duplicated across both
  FVM configuration files. Two installations on different dates produce different SDKs.
- CI clones the channel's branch instead of reading the project's version, so it is not even
  guaranteed to match the developer's machine.
- The CI SDK cache is named by channel, so one run may reuse an SDK downloaded weeks earlier and
  another may clone a fresh one, with nothing to indicate which. It is the same mistake made three
  times: pinning the channel *feels* like pinning the version.
