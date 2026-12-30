import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/core/utils/submission.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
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
  const CatalogPage({required this.canEdit, super.key});

  /// Whether the signed-in user may edit the catalog (BR-110). The router
  /// decides; the page only draws, or does not draw, the ways into the editor.
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<CatalogBloc>()..add(const CatalogEvent.opened()),
      child: CatalogPageBody(canEdit: canEdit),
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
/// right. The three ways into the editor are labelled buttons beside the search,
/// not icons she has to hover to decode.
class CatalogPageBody extends StatefulWidget {
  const CatalogPageBody({required this.canEdit, super.key});

  /// `false` for the assistant: the catalog is read-only — list, stock and
  /// prices, but not Nuevo producto, Editar, Contar, Registrar salida, Carga
  /// masiva, Categorías or Desactivar (decided 2026-12-09, BR-110, BR-113).
  final bool canEdit;

  @override
  State<CatalogPageBody> createState() => _CatalogPageBodyState();
}

class _CatalogPageBodyState extends State<CatalogPageBody> {
  final _search = TextEditingController();

  bool get canEdit => widget.canEdit;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(BuildContext context, String productId) {
    if (canEdit) context.go('/products/$productId/edit');
  }

  /// BR-93: quick add, with [barcode] filled in. The product it made comes back
  /// selected.
  Future<void> _create(CatalogBloc bloc, {String? barcode}) async {
    final createdId = await context.push<String>(
      Uri(
        path: '/products/new',
        queryParameters: barcode == null ? null : {'barcode': barcode},
      ).toString(),
    );
    if (createdId == null || !mounted) return;
    _search.clear();
    bloc.add(CatalogEvent.productCreated(createdId));
  }

  /// BR-65: the stocktake of [entry], in a dialog that stays open until the
  /// count was recorded or refused.
  void _count(
    BuildContext context,
    CatalogBloc bloc,
    ProductWithPackagings entry,
  ) {
    showStocktakeDialog(
      context,
      productName: entry.product.name,
      currentStock: entry.product.currentStock,
      countablePacks: entry.countablePacks,
      onSubmit: (units) => _save(
        bloc,
        CatalogEvent.stocktakeSubmitted(
          entry.product.id,
          entry.product.name,
          units,
        ),
      ),
    );
  }

  /// BR-62: an exit of [entry], in a dialog that stays open as [_count]'s.
  void _recordExit(
    BuildContext context,
    CatalogBloc bloc,
    ProductWithPackagings entry,
  ) {
    showStockExitDialog(
      context,
      productName: entry.product.name,
      currentStock: entry.product.currentStock,
      onSubmit: (exit) => _save(
        bloc,
        CatalogEvent.stockExitSubmitted(
          productId: entry.product.id,
          productName: entry.product.name,
          type: exit.type,
          units: exit.units,
          reason: exit.reason,
          amount: exit.amount,
        ),
      ),
    );
  }

  /// Sends a count or an exit, and answers why it was refused, or `null` once
  /// it was recorded.
  Future<String?> _save(CatalogBloc bloc, CatalogEvent submitted) async {
    final settled = bloc.stream.settled(
      (state) => state.isSavingCount,
      orElse: () => bloc.state,
    );
    bloc.add(submitted);
    final state = await settled;
    return state == null ? AppStrings.notAnswered : state.countError;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<CatalogBloc, CatalogState>(
        builder: (context, state) {
          final bloc = context.read<CatalogBloc>();
          final selected = state.selectedEntry;

          final main = Padding(
            padding: AppSpacing.pagePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The ways into the editor sit beside the search since the
                // shell took the bar (ADR-0013, 2026-12-10).
                Row(
                  spacing: AppSpacing.sm,
                  children: [
                    Expanded(
                      child: CatalogSearchField(
                        controller: _search,
                        onTermChanged: (term) =>
                            bloc.add(CatalogEvent.searchTermEntered(term)),
                        onBarcodeSubmitted: (barcode) =>
                            bloc.add(CatalogEvent.barcodeSubmitted(barcode)),
                        onCleared: () =>
                            bloc.add(const CatalogEvent.searchCleared()),
                        onSelectionMoved: (offset) =>
                            bloc.add(CatalogEvent.selectionMoved(offset)),
                        onSelectedOpened: () {
                          if (selected != null) {
                            _open(context, selected.product.id);
                          }
                        },
                      ),
                    ),
                    if (canEdit) ...[
                      OutlinedButton(
                        onPressed: () => context.go('/bulk-load'),
                        child: const Text(CatalogStrings.bulkLoad),
                      ),
                      OutlinedButton(
                        onPressed: () => context.go('/categories'),
                        child: const Text(CatalogStrings.manageCategories),
                      ),
                      FilledButton.icon(
                        onPressed: () => _create(bloc),
                        icon: const Icon(Icons.add),
                        label: const Text(CatalogStrings.newProduct),
                      ),
                    ],
                  ],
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
                            : () => _create(bloc, barcode: notFoundBarcode),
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
                        onAction: () => _create(bloc, barcode: typedBarcode),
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
                  onCount: !canEdit
                      ? null
                      : () {
                          if (selected != null) {
                            _count(context, bloc, selected);
                          }
                        },
                  onRecordExit: !canEdit
                      ? null
                      : () {
                          if (selected != null) {
                            _recordExit(context, bloc, selected);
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
