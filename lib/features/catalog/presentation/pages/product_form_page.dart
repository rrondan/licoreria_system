import 'dart:ui' show AppExitResponse;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/forms/validated_submit.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/dialog_shortcuts.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/product_form_bloc.dart';
import 'package:licoreria_system/features/catalog/presentation/forms/catalog_field_validators.dart';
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
      create: (_) => getIt<ProductFormBloc>()..add(ProductFormEvent.opened(id)),
      child: const ProductFormPageBody(),
    );
  }
}

/// The form itself, without the `BlocProvider` above it — public for the same
/// reason as `CatalogPageBody`: widget tests mount it with a BLoC they built.
class ProductFormPageBody extends StatefulWidget {
  const ProductFormPageBody({super.key});

  @override
  State<ProductFormPageBody> createState() => _ProductFormPageBodyState();
}

/// Holds the `Form` of the product's own fields: Save, in the bar, checks
/// them first and writes each error under its field (ADR-0039). What the
/// BLoC reports that belongs to no field (an invariant, a failed save) stays
/// in the notice at the top of the page, right under the Save button.
///
/// Leaving with something unsaved asks first (D45.3): by the back arrow, and
/// by closing the program, as the purchase does (D35). Nothing is stored before
/// "Guardar", so the answer covers every change.
class _ProductFormPageBodyState extends State<ProductFormPageBody> {
  final _formKey = GlobalKey<FormState>();
  late final AppLifecycleListener _exit;
  bool _isAsking = false;

  @override
  void initState() {
    super.initState();
    _exit = AppLifecycleListener(onExitRequested: _onExitRequested);
  }

  @override
  void dispose() {
    _exit.dispose();
    super.dispose();
  }

  /// While it saves there is nothing to ask: the window stays for the moment
  /// it takes, and then the form has nothing left unsaved.
  Future<AppExitResponse> _onExitRequested() async {
    final state = context.read<ProductFormBloc>().state;
    final saving = state is ProductFormReady && state.isSaving;
    final mayClose = !saving && await _mayLeave();
    return mayClose ? AppExitResponse.exit : AppExitResponse.cancel;
  }

  Future<void> _leave() async {
    if (await _mayLeave() && mounted) context.go('/');
  }

  /// Whether the draft may be dropped: asks when it has a change. A second
  /// request while it asks leaves the question as it is.
  Future<bool> _mayLeave() async {
    if (_isAsking) return false;
    if (!context.read<ProductFormBloc>().state.hasUnsavedChanges) return true;
    _isAsking = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => DialogShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              Navigator.of(context).pop(false),
        },
        child: AlertDialog(
          content: const Text(
            CatalogStrings.leaveProductFormQuestion,
            style: AppTextStyles.body,
          ),
          actionsPadding: AppSpacing.paddingLg,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(CatalogStrings.leaveProductFormBack),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(CatalogStrings.leaveProductFormConfirm),
            ),
          ],
        ),
      ),
    );
    _isAsking = false;
    return confirmed ?? false;
  }

  void _save(ProductFormBloc bloc) {
    // No form built means nothing checked, so nothing is saved (PR #8 review,
    // S9).
    final form = _formKey.currentState;
    if (form == null || !form.validateAndFocusFirstError()) return;
    bloc.add(const ProductFormEvent.submitted());
  }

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
    if (result == null) return;
    // All of it is drafted (ADR-0042). What it changes in the other packagings
    // is the BLoC's to decide; the page only forwards the result.
    bloc.add(ProductFormEvent.packagingSaved(result.$1, result.$2));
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
          '${entry.product.name}${AppStrings.detailSeparator}'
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(CatalogStrings.productSaved)),
        );
        context.go('/');
      },
      builder: (context, state) {
        final bloc = context.read<ProductFormBloc>();
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            await _leave();
          },
          child: Scaffold(
            appBar: AppBar(
              leading: BackButton(onPressed: _leave),
              title: const Text(CatalogStrings.editProductTitle),
              actions: [
                // Saving commits, so it is the teja filled button, never a
                // blue link (ADR-0037 semantic rule 3).
                if (state is ProductFormReady)
                  Padding(
                    padding: AppSpacing.horizontalPaddingLg,
                    child: FilledButton(
                      onPressed: state.isSaving ? null : () => _save(bloc),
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
              // Two columns at 1366×768 (ADR-0038): what the product is on the
              // left, in a fixed 360 px panel; what it is sold in on the right,
              // where the table has the width its seven columns need.
              ProductFormReady() => Padding(
                padding: AppSpacing.pagePadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (state.errorMessage != null) ...[
                      CatalogNotice(
                        message: state.errorMessage!,
                        isError: true,
                      ),
                      AppSpacing.verticalMd,
                    ],
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: AppSpacing.formColumnWidth,
                            child: Form(
                              key: _formKey,
                              autovalidateMode:
                                  AutovalidateMode.onUserInteractionIfError,
                              child: _ProductFields(state: state),
                            ),
                          ),
                          AppSpacing.horizontalLg,
                          Expanded(
                            child: ListView(
                              children: [
                                PackagingsTable(
                                  packagings: state.packagings,
                                  basePackagingId: state.basePackaging?.id,
                                  onAdd: () =>
                                      _openPackagingDialog(context, state),
                                  onEdit: (packaging) => _openPackagingDialog(
                                    context,
                                    state,
                                    existing: packaging,
                                  ),
                                ),
                                AppSpacing.verticalLg,
                                ReturnableLinksPanel(
                                  packagings: state.packagings,
                                  linksByPackagingId:
                                      state.returnableLinksByPackagingId,
                                  returnableProducts: state.returnableProducts,
                                  onAdd: (packaging) => _openPackagingDialog(
                                    context,
                                    state,
                                    existing: packaging,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            },
          ),
        );
      },
    );
  }
}

/// The product's own fields, as the form's left panel.
class _ProductFields extends StatelessWidget {
  const _ProductFields({required this.state});

  final ProductFormReady state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ProductFormBloc>();
    // A Material, not a DecoratedBox: the switch tiles paint their ink on the
    // nearest Material, and a coloured box in between would hide it.
    return Material(
      color: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusLg,
        side: BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: AppSpacing.paddingLg,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              initialValue: state.product.name,
              maxLength: TextLimits.name,
              buildCounter: TextLimits.counter,
              decoration: const InputDecoration(
                labelText: CatalogStrings.nameLabel,
              ),
              validator: CatalogFieldValidators.name,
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
              inputFormatters: TextLimits.wholeNumber,
              decoration: const InputDecoration(
                labelText: CatalogStrings.reorderLevelFieldLabel,
              ),
              // Until 2026-12-10 a mistyped level kept the old one without a
              // word; now it is reported under the field on Save (ADR-0039).
              validator: CatalogFieldValidators.reorderLevel,
              onChanged: (value) => bloc.add(
                ProductFormEvent.reorderLevelChanged(
                  int.tryParse(value) ?? state.product.reorderLevel,
                ),
              ),
            ),
            AppSpacing.verticalSm,
            const Divider(),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(CatalogStrings.isReturnableLabel),
              subtitle: const Text(
                CatalogStrings.isReturnableHelp,
                style: AppTextStyles.caption,
              ),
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
            AppSpacing.verticalMd,
            const Text(
              CatalogStrings.stockInUnitsHelp,
              style: AppTextStyles.caption,
            ),
          ],
        ),
      ),
    );
  }
}
