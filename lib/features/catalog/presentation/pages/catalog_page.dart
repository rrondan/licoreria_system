import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/widgets.dart';

/// The catalog screen — read and, since Phase 1, the hub for every write.
///
/// The page **composes and provides the BLoC** and nothing else (ADR-0011 rule 6).
/// There are no `_buildX` methods building whole sections: that is what an organism
/// is, and accumulating them is how six of the reference project's nine pages passed
/// their own declared limit, the largest at 483 lines.
///
/// `getIt` appears here and only here (ADR-0005 rule 5): the composition root is the
/// one place allowed to touch the container, and everything else receives its
/// dependencies through a constructor.
class CatalogPage extends StatelessWidget {
  const CatalogPage({
    required this.canEdit,
    this.cashStatus,
    this.userMenu,
    super.key,
  });

  /// Whether the signed-in user may edit the catalog (BR-110). The router
  /// decides; the page only draws, or does not draw, the ways into the editor.
  final bool canEdit;

  /// The cash session chip, from the `cash` feature by way of the router —
  /// the catalog does not import it (features never import each other).
  final Widget? cashStatus;

  /// Who is at the counter and "Cambiar usuario", from `core/navigation`.
  final Widget? userMenu;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<CatalogBloc>()..add(const CatalogEvent.opened()),
      child: CatalogPageBody(
        canEdit: canEdit,
        cashStatus: cashStatus,
        userMenu: userMenu,
      ),
    );
  }
}

/// The screen itself, without the `BlocProvider` above it.
///
/// Public so that widget tests can mount it with a BLoC they built, instead of
/// resetting the global container between cases — mutable global state in tests is
/// the cost ADR-0005 accepts openly, and this is how it stays contained.
///
/// **Master–detail at 1366×768** (ADR-0038): search, chips and a dense table on
/// the left; the selected product's detail in a fixed 400 px pane on the
/// right. The three ways out of the screen are labelled buttons in the bar,
/// not icons she has to hover to decode.
class CatalogPageBody extends StatelessWidget {
  const CatalogPageBody({
    required this.canEdit,
    this.cashStatus,
    this.userMenu,
    super.key,
  });

  /// `false` for the assistant: the catalog is read-only — list, stock and
  /// prices, but not Nuevo producto, Editar, Carga masiva, Categorías or
  /// Desactivar (decided 2026-12-09, BR-110, BR-113).
  final bool canEdit;
  final Widget? cashStatus;
  final Widget? userMenu;

  void _open(BuildContext context, String productId) {
    if (canEdit) context.go('/products/$productId/edit');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(CatalogStrings.pageTitle),
        actions: [
          if (canEdit) ...[
            OutlinedButton(
              onPressed: () => context.go('/bulk-load'),
              child: const Text(CatalogStrings.bulkLoad),
            ),
            AppSpacing.horizontalSm,
            OutlinedButton(
              onPressed: () => context.go('/categories'),
              child: const Text(CatalogStrings.manageCategories),
            ),
            AppSpacing.horizontalSm,
            FilledButton.icon(
              onPressed: () => context.go('/products/new'),
              icon: const Icon(Icons.add),
              label: const Text(CatalogStrings.newProduct),
            ),
            AppSpacing.horizontalLg,
          ],
          if (cashStatus case final cash?) ...[cash, AppSpacing.horizontalLg],
          if (userMenu case final menu?) menu,
          AppSpacing.horizontalXl,
        ],
      ),
      body: BlocBuilder<CatalogBloc, CatalogState>(
        builder: (context, state) {
          final bloc = context.read<CatalogBloc>();
          final selected = state.selectedEntry;

          final main = Padding(
            padding: AppSpacing.pagePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CatalogSearchField(
                  onTermChanged: (term) =>
                      bloc.add(CatalogEvent.searchTermEntered(term)),
                  onBarcodeSubmitted: (barcode) =>
                      bloc.add(CatalogEvent.barcodeSubmitted(barcode)),
                  onCleared: () => bloc.add(const CatalogEvent.searchCleared()),
                  onSelectionMoved: (offset) =>
                      bloc.add(CatalogEvent.selectionMoved(offset)),
                  onSelectedOpened: () {
                    if (selected != null) _open(context, selected.product.id);
                  },
                ),
                AppSpacing.verticalMd,
                // Exhaustive switch — ADR-0002 rule 2. `.when(...)` is forbidden
                // here precisely because it would keep compiling when a variant
                // is added, which is the one moment the compiler should object.
                ...switch (state) {
                  CatalogLoading() => const [
                    Expanded(
                      child: Center(child: Text(CatalogStrings.loading)),
                    ),
                  ],
                  CatalogReady(:final notice, :final notFoundBarcode) => [
                    if (notice != null) ...[
                      CatalogNotice(
                        message: notice,
                        // BR-93: an unknown barcode offers to create the
                        // product, with the code already loaded.
                        actionLabel: notFoundBarcode == null || !canEdit
                            ? null
                            : CatalogStrings.newProduct,
                        onAction: notFoundBarcode == null || !canEdit
                            ? null
                            : () => context.go(
                                '/products/new?barcode=$notFoundBarcode',
                              ),
                      ),
                      AppSpacing.verticalMd,
                    ] else if (state.creatableBarcode case final typedBarcode?
                        when canEdit) ...[
                      // BR-93 without Enter: a code typed by hand is offered
                      // the same way a scanned one is.
                      CatalogNotice(
                        message: AppStrings.replace(
                          CatalogStrings.typedBarcodeCreatable,
                          {'barcode': typedBarcode},
                        ),
                        actionLabel: CatalogStrings.newProduct,
                        onAction: () =>
                            context.go('/products/new?barcode=$typedBarcode'),
                      ),
                      AppSpacing.verticalMd,
                    ],
                    ..._listing(context, state),
                  ],
                  // The failure keeps the table underneath it. A screen that
                  // blanks over a transient failure is worse at a counter than
                  // a screen carrying a warning.
                  CatalogFailure(:final message) => [
                    CatalogNotice(message: message, isError: true),
                    AppSpacing.verticalMd,
                    ..._listing(context, state),
                  ],
                },
              ],
            ),
          );

          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: main),
              if (state is! CatalogLoading)
                CatalogDetailPane(
                  entry: selected,
                  categoryName: selected == null
                      ? ''
                      : state.categoryNameOf(selected.product.categoryId),
                  onEdit: !canEdit
                      ? null
                      : () {
                          if (selected != null) {
                            _open(context, selected.product.id);
                          }
                        },
                  onToggleActive: !canEdit
                      ? null
                      : (isActive) {
                          if (selected == null) return;
                          bloc.add(
                            CatalogEvent.productActiveToggled(
                              selected.product.id,
                              isActive,
                            ),
                          );
                        },
                ),
            ],
          );
        },
      ),
    );
  }

  /// The chips and the table: the same for a ready catalog and for one
  /// showing a failure on top.
  List<Widget> _listing(BuildContext context, CatalogState state) {
    final bloc = context.read<CatalogBloc>();
    return [
      CatalogFilterBar(
        state: state,
        onSelected: (filter) => bloc.add(CatalogEvent.filterSelected(filter)),
      ),
      AppSpacing.verticalMd,
      Expanded(
        child: CatalogTable(
          entries: state.visibleProducts,
          selectedProductId: state.selectedEntry?.product.id,
          categoryNameOf: state.categoryNameOf,
          emptyMessage: _emptyMessage(state),
          onSelected: (id) => bloc.add(CatalogEvent.productSelected(id)),
          onOpened: (id) => _open(context, id),
        ),
      ),
    ];
  }

  /// Which of the empty cases this is. They are different situations and get
  /// different sentences.
  String _emptyMessage(CatalogState state) {
    if (state.isCatalogEmpty) return CatalogStrings.emptyCatalog;
    if (state.currentSearchTerm.isEmpty) return CatalogStrings.emptyFilter;
    return AppStrings.replace(CatalogStrings.emptySearch, {
      'term': state.currentSearchTerm,
    });
  }
}
