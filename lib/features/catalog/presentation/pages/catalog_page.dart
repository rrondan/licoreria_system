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
  const CatalogPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<CatalogBloc>()..add(const CatalogEvent.opened()),
      child: const CatalogPageBody(),
    );
  }
}

/// The screen itself, without the `BlocProvider` above it.
///
/// Public so that widget tests can mount it with a BLoC they built, instead of
/// resetting the global container between cases — mutable global state in tests is
/// the cost ADR-0005 accepts openly, and this is how it stays contained.
class CatalogPageBody extends StatelessWidget {
  const CatalogPageBody({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(CatalogStrings.pageTitle),
        actions: [
          IconButton(
            tooltip: CatalogStrings.manageCategories,
            icon: const Icon(Icons.category_outlined),
            onPressed: () => context.go('/categories'),
          ),
          IconButton(
            tooltip: CatalogStrings.bulkLoad,
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: () => context.go('/bulk-load'),
          ),
          IconButton(
            tooltip: CatalogStrings.newProduct,
            icon: const Icon(Icons.add),
            onPressed: () => context.go('/products/new'),
          ),
        ],
      ),
      body: Padding(
        padding: AppSpacing.pagePadding,
        child: BlocBuilder<CatalogBloc, CatalogState>(
          builder: (context, state) {
            final bloc = context.read<CatalogBloc>();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CatalogSearchField(
                  onTermChanged: (term) =>
                      bloc.add(CatalogEvent.searchTermEntered(term)),
                  onBarcodeSubmitted: (barcode) =>
                      bloc.add(CatalogEvent.barcodeSubmitted(barcode)),
                  onCleared: () => bloc.add(const CatalogEvent.searchCleared()),
                ),
                AppSpacing.verticalLg,
                // Exhaustive switch — ADR-0002 rule 2. `.when(...)` is forbidden
                // here precisely because it would keep compiling when a variant is
                // added, which is the one moment the compiler should object.
                Expanded(
                  child: switch (state) {
                    CatalogLoading() => const Center(
                      child: Text(CatalogStrings.loading),
                    ),
                    CatalogReady(
                      :final highlightedProductId,
                      :final notice,
                      :final notFoundBarcode,
                    ) =>
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (notice != null) ...[
                            CatalogNotice(
                              message: notice,
                              // BR-93: an unknown barcode offers to create the
                              // product, with the code already loaded.
                              actionLabel: notFoundBarcode == null
                                  ? null
                                  : CatalogStrings.newProduct,
                              onAction: notFoundBarcode == null
                                  ? null
                                  : () => context.go(
                                      '/products/new?barcode=$notFoundBarcode',
                                    ),
                            ),
                            AppSpacing.verticalMd,
                          ] else if (state.creatableBarcode
                              case final typedBarcode?) ...[
                            // BR-93 without Enter: a code typed by hand is
                            // offered the same way a scanned one is.
                            CatalogNotice(
                              message: AppStrings.replace(
                                CatalogStrings.typedBarcodeCreatable,
                                {'barcode': typedBarcode},
                              ),
                              actionLabel: CatalogStrings.newProduct,
                              onAction: () => context.go(
                                '/products/new?barcode=$typedBarcode',
                              ),
                            ),
                            AppSpacing.verticalMd,
                          ],
                          Expanded(
                            child: CatalogList(
                              entries: state.visibleProducts,
                              highlightedProductId: highlightedProductId,
                              emptyMessage: _emptyMessage(state),
                              onEdit: (id) => context.go('/products/$id/edit'),
                              onToggleActive: (id, isActive) => bloc.add(
                                CatalogEvent.productActiveToggled(
                                  id,
                                  isActive,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    CatalogFailure(:final message) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // The failure keeps the list underneath it. A screen that
                        // blanks over a transient failure is worse at a counter
                        // than a screen carrying a warning.
                        CatalogNotice(message: message, isError: true),
                        AppSpacing.verticalMd,
                        Expanded(
                          child: CatalogList(
                            entries: state.visibleProducts,
                            emptyMessage: _emptyMessage(state),
                            onEdit: (id) => context.go('/products/$id/edit'),
                            onToggleActive: (id, isActive) => bloc.add(
                              CatalogEvent.productActiveToggled(id, isActive),
                            ),
                          ),
                        ),
                      ],
                    ),
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Which of the two empty cases this is. They are different situations and get
  /// different sentences.
  String _emptyMessage(CatalogState state) {
    if (state.isCatalogEmpty) return CatalogStrings.emptyCatalog;
    return AppStrings.replace(CatalogStrings.emptySearch, {
      'term': state.currentSearchTerm,
    });
  }
}
