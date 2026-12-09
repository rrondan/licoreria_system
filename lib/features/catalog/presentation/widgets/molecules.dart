/// Molecules barrel — ADR-0011, rule 3.
///
/// A molecule composes two or more atoms and may hold local UI state, but has no
/// BLoC dependency. That is the criterion: **composition and coupling, not line
/// count**. The 25-line limit is gone because 14 of the reference project's 15 atoms
/// violated it, and a rule broken 93% of the time is noise that discredits the rest
/// of the document.
library;

export 'molecules/packaging_chips.dart';
export 'molecules/product_chips.dart';
