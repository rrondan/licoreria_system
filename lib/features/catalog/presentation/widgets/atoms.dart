/// Atoms barrel — ADR-0011, rule 3.
///
/// Barrels are the rule that transferred with **100% compliance**: 6 of 6 features
/// in the reference project had all of theirs, correct and complete, without one
/// exception. It is the only rule adopted unchanged.
///
/// Pages import only `widgets.dart`; these sub-barrels exist so that moving a widget
/// between folders does not break its consumers.
library;

export 'atoms/choice_button.dart';
export 'atoms/filter_pill.dart';
export 'atoms/info_chip.dart';
export 'atoms/stat_tile.dart';
export 'atoms/stock_badge.dart';
