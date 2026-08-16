/// The catalog's widget barrel — the only one a page imports.
///
/// `CLAUDE.md` requires four files here: `atoms.dart`, `molecules.dart`,
/// `organisms.dart` and this one. ADR-0011 rule 3 also lists `skeletons.dart`; there
/// are no skeletons in this slice, because the catalog's loading state is a single
/// line of text rather than a mirrored layout, and a barrel exporting nothing would
/// be ceremony. Noted as a discrepancy between the two documents rather than
/// resolved silently.
library;

export 'atoms.dart';
export 'molecules.dart';
export 'organisms.dart';
