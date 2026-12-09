import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/product_form_bloc.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/widgets.dart';

/// The full product editor — **existing products only**. Creation is always
/// quick add's job (2026-08-16 decision); this is where `reorderLevel`,
/// `isReturnable`, a second packaging, and returnable links get filled in.
class ProductFormPage extends StatelessWidget {
  const ProductFormPage({required this.productId, super.key});

  final String? productId;

  @override
  Widget build(BuildContext context) {
    final id = productId;
    if (id == null) {
      // Defensive: the router only ever builds this route with a path
      // parameter present. Reaching this means a link was hand-typed wrong.
      return const Scaffold(
        body: Center(child: Text(CatalogStrings.routeNotFoundMessage)),
      );
    }
    return BlocProvider(
      create: (_) =>
          getIt<ProductFormBloc>()..add(ProductFormEvent.opened(id)),
      child: const ProductFormPageBody(),
    );
  }
}

/// The form itself, without the `BlocProvider` above it — public for the same
/// reason as `CatalogPageBody`: widget tests mount it with a BLoC they built.
class ProductFormPageBody extends StatelessWidget {
  const ProductFormPageBody({super.key});

  Future<void> _openPackagingDialog(
    BuildContext context,
    ProductFormReady state, {
    Packaging? existing,
  }) async {
    final bloc = context.read<ProductFormBloc>();
    final isBase = existing != null && existing.id == state.basePackaging?.id;
    final result = await showPackagingDialog(
      context,
      productId: state.product.id,
      productIsChillable: state.product.isChillable,
      returnableProducts: state.returnableProducts,
      existing: existing,
      isBasePackaging: isBase,
      existingLinks: existing == null
          ? const []
          : state.returnableLinksByPackagingId[existing.id] ?? const [],
    );
    if (result != null) {
      bloc.add(ProductFormEvent.packagingSaved(result.$1, result.$2));
    }
  }

  /// D6.1, decided 2026-12-09: she is told which packagings will stop
  /// charging this envase's deposit before the links are removed. Dismissing
  /// the dialog any other way counts as backing out.
  Future<void> _confirmUnlink(
    BuildContext context,
    List<ProductWithPackagings> linking,
  ) async {
    final bloc = context.read<ProductFormBloc>();
    final labels = [
      for (final entry in linking)
        for (final packaging in entry.packagings)
          '${entry.product.name}${CatalogStrings.detailSeparator}'
              '${packaging.name}',
    ];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          labels.length == 1
              ? CatalogStrings.unlinkConfirmTitleOne
              : AppStrings.replace(CatalogStrings.unlinkConfirmTitleMany, {
                  'count': '${labels.length}',
                }),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final label in labels) Text(label),
              AppSpacing.verticalMd,
              const Text(CatalogStrings.unlinkConfirmMessage),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(CatalogStrings.unlinkConfirmAction),
          ),
        ],
      ),
    );
    bloc.add(
      confirmed ?? false
          ? const ProductFormEvent.unlinkConfirmed()
          : const ProductFormEvent.unlinkDeclined(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProductFormBloc, ProductFormState>(
      listenWhen: (previous, current) =>
          current is ProductFormReady &&
          previous is ProductFormReady &&
          (current.saveToken != previous.saveToken ||
              (current.packagingsToUnlink != null &&
                  previous.packagingsToUnlink == null)),
      listener: (context, state) {
        if (state case ProductFormReady(:final packagingsToUnlink?)) {
          _confirmUnlink(context, packagingsToUnlink);
          return;
        }
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text(CatalogStrings.productSaved)));
        context.go('/');
      },
      builder: (context, state) {
        final bloc = context.read<ProductFormBloc>();
        return Scaffold(
          appBar: AppBar(
            title: Text(
              state is ProductFormReady
                  ? state.product.name
                  : CatalogStrings.editProductTitle,
            ),
            actions: [
              // Saving commits, so it is the teja filled button, never a
              // blue link (ADR-0037 semantic rule 3).
              if (state is ProductFormReady)
                Padding(
                  padding: AppSpacing.horizontalPaddingMd,
                  child: FilledButton(
                    onPressed: state.isSaving
                        ? null
                        : () => bloc.add(const ProductFormEvent.submitted()),
                    child: Text(
                      state.isSaving
                          ? CatalogStrings.loading
                          : CatalogStrings.saveProduct,
                    ),
                  ),
                ),
            ],
          ),
          body: switch (state) {
            ProductFormLoading() => const Center(
              child: Text(CatalogStrings.loading),
            ),
            // Nothing to edit: a draft without its stored returnable links
            // would delete them on save. Retry reads them again — the failure
            // may be transient (PR #1 follow-up review); the back button is
            // the other way out.
            ProductFormFailure(:final message) => Padding(
              padding: AppSpacing.pagePadding,
              child: Align(
                alignment: Alignment.topCenter,
                child: CatalogNotice(
                  message: message,
                  isError: true,
                  actionLabel: AppStrings.retry,
                  onAction: () =>
                      bloc.add(const ProductFormEvent.retryRequested()),
                ),
              ),
            ),
            ProductFormReady() => SingleChildScrollView(
              padding: AppSpacing.pagePadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.errorMessage != null) ...[
                    Text(
                      state.errorMessage!,
                      style: AppTextStyles.error,
                    ),
                    AppSpacing.verticalMd,
                  ],
                  TextFormField(
                    initialValue: state.product.name,
                    decoration: const InputDecoration(
                      labelText: CatalogStrings.nameLabel,
                    ),
                    onChanged: (value) =>
                        bloc.add(ProductFormEvent.nameChanged(value)),
                  ),
                  AppSpacing.verticalMd,
                  DropdownButtonFormField<String>(
                    initialValue: state.product.categoryId,
                    decoration: const InputDecoration(
                      labelText: CatalogStrings.categoryLabel,
                    ),
                    items: [
                      for (final category in state.categories)
                        DropdownMenuItem(
                          value: category.id,
                          child: Text(category.name),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        bloc.add(ProductFormEvent.categorySelected(value));
                      }
                    },
                  ),
                  AppSpacing.verticalMd,
                  TextFormField(
                    initialValue: '${state.product.reorderLevel}',
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: CatalogStrings.reorderLevelLabel,
                    ),
                    onChanged: (value) => bloc.add(
                      ProductFormEvent.reorderLevelChanged(
                        int.tryParse(value) ?? state.product.reorderLevel,
                      ),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(CatalogStrings.isReturnableLabel),
                    value: state.product.isReturnable,
                    onChanged: (value) =>
                        bloc.add(ProductFormEvent.returnableToggled(value)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(CatalogStrings.isChillableLabel),
                    value: state.product.isChillable,
                    onChanged: (value) =>
                        bloc.add(ProductFormEvent.chillableToggled(value)),
                  ),
                  AppSpacing.verticalLg,
                  Row(
                    children: [
                      Text(
                        CatalogStrings.packagingsLabel,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () => _openPackagingDialog(context, state),
                        icon: const Icon(Icons.add),
                        label: const Text(CatalogStrings.addPackaging),
                      ),
                    ],
                  ),
                  for (final packaging in state.packagings)
                    _PackagingTile(
                      packaging: packaging,
                      isBase: packaging.id == state.basePackaging?.id,
                      onEdit: () => _openPackagingDialog(
                        context,
                        state,
                        existing: packaging,
                      ),
                      onToggleActive: () => bloc.add(
                        ProductFormEvent.packagingActiveToggled(
                          packaging.id,
                          !packaging.isActive,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          },
        );
      },
    );
  }
}

class _PackagingTile extends StatelessWidget {
  const _PackagingTile({
    required this.packaging,
    required this.isBase,
    required this.onEdit,
    required this.onToggleActive,
  });

  final Packaging packaging;
  final bool isBase;
  final VoidCallback onEdit;
  final VoidCallback onToggleActive;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(packaging.name),
      subtitle: Text(
        [
          AppStrings.replace(CatalogStrings.factorSuffix, {
            'factor': '${packaging.factor}',
          }),
          if (packaging.price != null) Money.format(packaging.price!),
          if (!packaging.isActive) CatalogStrings.inactive,
          if (isBase) CatalogStrings.basePackagingBadge,
          if (packaging.isDefault) CatalogStrings.defaultPackaging,
        ].join(CatalogStrings.detailSeparator),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: CatalogStrings.editPackagingTitle,
            icon: const Icon(Icons.edit_outlined),
            onPressed: onEdit,
          ),
          if (!isBase)
            IconButton(
              tooltip: packaging.isActive
                  ? CatalogStrings.deactivatePackaging
                  : CatalogStrings.reactivatePackaging,
              icon: Icon(
                packaging.isActive
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
              onPressed: onToggleActive,
            ),
        ],
      ),
    );
  }
}
