import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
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
      child: const _QuickAddPageBody(),
    );
  }
}

class _QuickAddPageBody extends StatelessWidget {
  const _QuickAddPageBody();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(CatalogStrings.quickAddTitle)),
      body: BlocConsumer<QuickAddBloc, QuickAddState>(
        listenWhen: (previous, current) =>
            current is QuickAddReady &&
            (previous is! QuickAddReady ||
                current.saveToken != previous.saveToken),
        listener: (context, state) {
          if (state is QuickAddReady && state.saveToken > 0) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text(CatalogStrings.quickAddSaved)));
            context.go('/');
          }
        },
        builder: (context, state) {
          final bloc = context.read<QuickAddBloc>();
          return switch (state) {
            QuickAddLoading() => const Center(
              child: Text(CatalogStrings.loading),
            ),
            QuickAddReady() => SingleChildScrollView(
              padding: AppSpacing.pagePadding,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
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
                  onSubmitted: () => bloc.add(const QuickAddEvent.submitted()),
                ),
              ),
            ),
          };
        },
      ),
    );
  }
}
