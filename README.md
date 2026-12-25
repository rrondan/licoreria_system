# licoreria_system

Point of sale and inventory for a neighborhood liquor store in Peru. Windows desktop application
built with Flutter, **100% offline**, with SQLite as the single source of truth.

> A real project: it replaces the "by eye" bookkeeping of a store that today records neither sales
> nor inventory. The store's data does not live in this repository.

---

## The problem

A liquor store that receives merchandise in packs of 6, 12, 15 and 24 units, and sells it both by
unit and by pack, at independent prices. It also charges more when the product is chilled, handles
returnable bottles and crates with deposits, runs tabs for regulars, and is registered under the
Nuevo RUS — a Peruvian tax regime with a monthly threshold whose breach has retroactive
consequences.

None of that fits a generic POS, and none of the available ones work without internet.

## Design decisions that define the project

**Stock lives in base units, always.** Packs are a way of counting, not a unit of inventory. A
crate of 12 and a loose bottle are the same product with different packagings.

**The barcode is optional on a packaging.** Most shrink-wrapped packs in the Peruvian market carry
no barcode of their own: only the individual bottle has an EAN-13. A model that requires a barcode
per packaging does not represent the reality of the business.

**Chilling is a surcharge, not a packaging.** And it does not scale with the factor: a chilled
bottle adds S/1.00, a chilled crate S/5.00, not S/12.00.

**Reports group by business day, not by calendar date.** The store sometimes trades until 1 a.m. A
sale at 00:30 belongs to the previous day.

**Printing never blocks a sale.** The receipt is rendered to ESC/POS bytes and enqueued; a printer
failure cannot cost a sale.

**Reports read snapshots, never live joins.** Raising a product's price today cannot alter last
month's report.

## Architecture

Clean Architecture with vertical slices. Three layers per feature, domain in pure Dart.

```
lib/
├── core/            # design system, DI, errors, database, utilities
└── features/
    └── <feature>/
        ├── domain/          # entities, contracts, use cases
        ├── data/            # datasources, repositories
        └── presentation/    # BLoC, pages, widgets
```

Two principles run through everything:

- **Reactive reads, transactional commands.** Live UI reads return `Stream<T>` built with drift's
  `watch`; commands return `Future<Result<T, AppError>>`. The UI stays consistent on its own, with
  no reload events.
- **The transactional boundary is the repository.** Recording a sale touches six tables in a single
  atomic transaction; the domain never knows about the database.

## Stack

| Area | Choice |
|---|---|
| UI | Flutter Desktop (Windows), Material 3 |
| State | `flutter_bloc` + `freezed` |
| Persistence | `drift` over SQLite, with versioned and verified migrations |
| DI | `get_it` + `injectable` |
| Errors | Own sealed `Result<T, AppError>` |
| Hardware | `dart:ffi` + `package:win32` for ESC/POS printing |
| Tests | `flutter_test`, `bloc_test`, `mocktail` |
| Packaging | Inno Setup |

Target hardware: 3nStar SC050 1D scanner (USB HID) and an 80 mm thermal printer.

## Platforms and CI

**Windows is both the development and the deployment target; macOS must keep compiling**
(ADR-0035, superseding ADR-0032). The second platform is what keeps the Windows-specific parts
honestly behind domain contracts with fakes (ADR-0028), which in turn is what makes the sale flow
testable without a printer.

Two [GitHub Actions](.github/workflows/) workflows run on every pull request and on `main`,
unless only documents change (ADR-0040).
[`windows.yml`](.github/workflows/windows.yml), on `windows-latest`: `pub get` → codegen →
format → `analyze` → `test --coverage` → architecture check → `build windows --release` → the
installer, which is installed, updated and uninstalled there before it is published as a
downloadable artifact.
[`macos.yml`](.github/workflows/macos.yml), on `macos-latest`: codegen → `build macos --debug`, so the secondary platform cannot break unnoticed.

That artifact is not incidental. It means a visit to the store does not require compiling there.

## Language

**Code and documentation are in English.** The project is Peruvian and the shopkeeper speaks
Spanish, so the boundary is drawn deliberately:

- **Peruvian regulatory and service names are not translated** — `RUC`, `NRUS`, `SUNAT`, `Boleta`,
  `Yape`, `Plin`. `Boleta` in particular is a SUNAT-regulated tax document; translating it to
  `Receipt` would merge it with the internal slip, which *is* a `Receipt`, and that distinction has
  legal consequences.
- **The receipt template stays in Spanish**, because the customer reads it at the counter.
- **[The user manual](docs/manual/) stays in Spanish**, because the administrator and the assistant read it.
- **[The glossary](docs/product/02-glossary.md) is bidirectional**: every entry gives the English
  term, its code identifier, and the Spanish word the shopkeeper uses. Requirements arrive as
  *"me quedan tres jabas"*, and the glossary is what turns that into `Crate`. It also documents ten
  **false friends** — why `Packaging` and not `Presentation`, why `Returnable` and not `Container`.

That mapping is the point: nothing should be lost between what the user says and what the code
says.

## Process

The project was documented before it was written. Decisions are not made in the code.

- **32 ADRs** with context, rejected alternatives and accepted costs
- **Data model** with declared invariants and their verification assigned
- **63 business rules** identified (`BR-XX`) and traceable from the tests
- **23 invariants** with mechanism, named test and phase — eleven of them not expressible as
  constraints, which is exactly the set that gets forgotten
- **Glossary and lexicon** as a bidirectional bridge to the business vocabulary
- **Four agent commands** in `.claude/commands/`, including a checker that audits the code against
  the project's ten prohibitions

That last one is what interests me most: it turns written conventions into an executable check,
which is precisely what tends to be missing when a team documents rules nobody verifies.

## Documentation

| Path | Contents |
|---|---|
| [`docs/product/`](docs/product/) | Vision and scope, glossary, operational flows, ES→EN lexicon |
| [`docs/domain/`](docs/domain/) | Data model, business rules, test data, invariants |
| [`docs/architecture/adr/`](docs/architecture/adr/) | Architecture decision records |
| [`docs/hardware/`](docs/hardware/) | ESC/POS printer and HID scanner |
| [`docs/plan/`](docs/plan/) | Roadmap by phase and current status |
| [`docs/qa/`](docs/qa/) | Test cases run by hand or by an agent in the real app |
| [`CLAUDE.md`](CLAUDE.md) | Always-applicable conventions |

## Status

**Phase 0 — Foundations.** See [`docs/plan/status.md`](docs/plan/status.md) for the real status and
the open blockers.

## Running it

```bash
fvm flutter pub get
fvm dart run build_runner build --delete-conflicting-outputs

fvm flutter run -d windows --dart-define=SEED=demo   # development and deployment target
fvm flutter run -d macos --dart-define=SEED=demo     # secondary, must keep compiling
```

The `SEED=demo` flag loads a fictional catalog that exercises every edge case in the domain.
See [`docs/domain/03-test-data.md`](docs/domain/03-test-data.md).

Without `SEED`, selling needs a license for the PC (BR-128). To try that, make a throwaway pair of
keys with `fvm dart run tool/license.dart keys --dir <a folder outside the repository>`, and give the
app a code and the public key when it is compiled. A release build ignores both:

| Value | What it replaces |
|---|---|
| `--dart-define=LICENSE_PC_CODE=TEST-TEST-TEST-TEST` | The code of this PC |
| `--dart-define=LICENSE_PUBLIC_KEY=<Base64>` | The developer's public keys |

## Privacy

This repository contains no real business data. Trade name, RUC, address, phone, prices and
customers are captured by the first-run wizard and live only in the local database on the store's
PC.

## License

[PolyForm Noncommercial 1.0.0](LICENSE). You can read the code and try it for any noncommercial
purpose; commercial use needs my permission. The versions published before this change stay under
the MIT license.
