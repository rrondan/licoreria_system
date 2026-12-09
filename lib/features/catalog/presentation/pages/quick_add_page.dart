import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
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
/// chained: one save, then back to the catalog.
class QuickAddPage extends StatelessWidget {
  const QuickAddPage({required this.initialBarcode, super.key});

  final String? initialBarcode;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<QuickAddBloc>()
        ..add(QuickAddEvent.opened(barcode: initialBarcode, chained: false)),
      child: const QuickAddPageBody(),
    );
  }
}

class QuickAddPageBody extends StatelessWidget {
  const QuickAddPageBody({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.go('/')),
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
            context.go('/');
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
                            onCancelled: () => context.go('/'),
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
