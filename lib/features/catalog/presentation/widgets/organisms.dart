/// Organisms barrel — ADR-0011, rule 3.
///
/// Organisms are feature-specific and are the level allowed to connect to a BLoC.
/// Promotion to `core/design_system/` happens only when a **second** feature needs
/// the widget (rule 2) — promoting in anticipation is how a design system grows
/// faster than its use, and the reference project reached ~90 components that way.
library;

export 'organisms/catalog_list.dart';
export 'organisms/catalog_notice.dart';
export 'organisms/catalog_product_card.dart';
export 'organisms/catalog_search_field.dart';
export 'organisms/packaging_dialog.dart';
export 'organisms/quick_add_form.dart';
