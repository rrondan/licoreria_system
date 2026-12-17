/// Organisms barrel — ADR-0011, rule 3.
///
/// Organisms are feature-specific and are the level allowed to connect to a BLoC.
/// Promotion to `core/design_system/` happens only when a **second** feature needs
/// the widget (rule 2) — promoting in anticipation is how a design system grows
/// faster than its use, and the reference project reached ~90 components that way.
library;

export 'organisms/bulk_load_session_list.dart';
export 'organisms/catalog_detail_pane.dart';
export 'organisms/catalog_filter_bar.dart';
export 'organisms/catalog_notice.dart';
export 'organisms/catalog_search_field.dart';
export 'organisms/catalog_table.dart';
export 'organisms/category_create_field.dart';
export 'organisms/category_row.dart';
export 'organisms/packaging_card.dart';
export 'organisms/packaging_dialog.dart';
export 'organisms/packagings_table.dart';
export 'organisms/quick_add_form.dart';
export 'organisms/returnable_links_panel.dart';
export 'organisms/stock_exit_dialog.dart';
export 'organisms/stocktake_dialog.dart';
