import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/quick_add_bloc.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/widgets.dart';

/// The standalone quick-add screen — BR-93.
///
/// Reached two ways, both landing here rather than on the full product form:
/// an unknown scanned barcode (`/products/new?barcode=...`) and the "Nuevo
/// producto" button on the catalog listing (`/products/new`, no query). Not
/// chained: one save, then back to the catalog. It pops with the id of the
/// product saved, which the catalog selects, or with `null` when she left
/// without saving.
///
/// **From a sale** (`/sale/new-product?barcode=...`, BR-93, BR-114) it was
/// pushed over the sales screen, so it pops back to it with `true` when a
/// product was saved and `false` when she left without saving: the sale puts
/// the new product in the cart and goes on. Both roles reach it that way; the
/// assistant's product is marked pending review by the use case.
class QuickAddPage extends StatelessWidget {
  const QuickAddPage({
    required this.initialBarcode,
    this.returnsToSale = false,
    super.key,
  });

  final String? initialBarcode;

  /// Opened from the sales screen: leave by popping back to it.
  final bool returnsToSale;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<QuickAddBloc>()
        ..add(QuickAddEvent.opened(barcode: initialBarcode, chained: false)),
      child: QuickAddPageBody(returnsToSale: returnsToSale),
    );
  }
}

class QuickAddPageBody extends StatefulWidget {
  const QuickAddPageBody({this.returnsToSale = false, super.key});

  final bool returnsToSale;

  @override
  State<QuickAddPageBody> createState() => _QuickAddPageBodyState();
}

class _QuickAddPageBodyState extends State<QuickAddPageBody> {
  /// A save that answered while her tab was hidden: what to leave with once
  /// she is back.
  ({String? savedId})? _leaving;

  bool get _isShown => TickerMode.valuesOf(context).enabled;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final leaving = _leaving;
    if (leaving == null || !_isShown) return;
    _leaving = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _leave(context, savedId: leaving.savedId);
    });
  }

  /// Back to where she came from: the sale, saying whether a product was
  /// saved, or the catalog, saying which.
  ///
  /// With its own navigator, and only from her tab. `context.pop` acts on the
  /// open tab, or on a question open over it; and go_router keeps the stack of
  /// a hidden tab as it was, so a page popped there would come back.
  void _leave(BuildContext context, {String? savedId}) {
    // Already on its way out, as when she went back while it saved: popping
    // again would close the screen behind, and the cart on it.
    if (!(ModalRoute.of(context)?.isActive ?? false)) return;
    if (!_isShown) {
      _leaving = (savedId: savedId);
      return;
    }
    final navigator = Navigator.of(context);
    if (widget.returnsToSale) {
      navigator.pop(savedId != null);
    } else {
      navigator.pop(savedId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => _leave(context)),
        title: const Text(CatalogStrings.quickAddTitle),
      ),
      body: BlocConsumer<QuickAddBloc, QuickAddState>(
        listenWhen: (previous, current) =>
            current is QuickAddReady &&
            (previous is! QuickAddReady ||
                current.saveToken != previous.saveToken),
        listener: (context, state) {
          if (state is QuickAddReady && state.saveToken > 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text(CatalogStrings.quickAddSaved)),
            );
            _leave(context, savedId: state.lastAddedProductId);
          }
        },
        builder: (context, state) {
          final bloc = context.read<QuickAddBloc>();
          return switch (state) {
            QuickAddLoading() => const Center(
              child: Text(CatalogStrings.loading),
            ),
            // A 680 px panel and a 300 px aside, centred (ADR-0038). The
            // design's "Venta en espera" card above the help waits for the
            // sale screen of Phase 2, which is what it describes.
            QuickAddReady() => SingleChildScrollView(
              padding: AppSpacing.pagePadding,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: AppSpacing.quickAddPanelWidth,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppSpacing.borderRadiusLg,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Padding(
                        padding: AppSpacing.paddingXl,
                        child: Material(
                          type: MaterialType.transparency,
                          child: QuickAddForm(
                            state: state,
                            onBarcodeChanged: (value) =>
                                bloc.add(QuickAddEvent.barcodeChanged(value)),
                            onNameChanged: (value) =>
                                bloc.add(QuickAddEvent.nameChanged(value)),
                            onCategorySelected: (value) =>
                                bloc.add(QuickAddEvent.categorySelected(value)),
                            onPriceChanged: (value) =>
                                bloc.add(QuickAddEvent.priceChanged(value)),
                            onChillableToggled: (value) =>
                                bloc.add(QuickAddEvent.chillableToggled(value)),
                            onSurchargeChanged: (value) =>
                                bloc.add(QuickAddEvent.surchargeChanged(value)),
                            onSubmitted: () =>
                                bloc.add(const QuickAddEvent.submitted()),
                            onCancelled: () => _leave(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                  AppSpacing.horizontalXl,
                  const SizedBox(
                    width: AppSpacing.quickAddAsideWidth,
                    child: Text(
                      CatalogStrings.quickAddHelp,
                      style: AppTextStyles.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          };
        },
      ),
    );
  }
}
