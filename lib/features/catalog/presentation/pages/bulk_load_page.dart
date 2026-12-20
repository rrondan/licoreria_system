import 'dart:ui' show AppExitResponse;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/core/navigation/app_shell.dart';
import 'package:licoreria_system/core/navigation/leave_questions.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/quick_add_bloc.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/widgets.dart';

/// Bulk load mode — the roadmap's "walk the shop with the scanner" screen.
///
/// Chains [QuickAddBloc] in `chained: true` mode: a save resets the form to a
/// blank entry, focus lands back on the barcode field, and category + chilled
/// carry over from the product just added (2026-08-16 decision — a shelf is
/// usually one category). The session counter, the list of what the session
/// added, and undo are what this screen
/// adds over the standalone quick-add page; the fields themselves are the
/// same [QuickAddForm].
class BulkLoadPage extends StatelessWidget {
  const BulkLoadPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<QuickAddBloc>()
            ..add(const QuickAddEvent.opened(barcode: null, chained: true)),
      child: const BulkLoadPageBody(),
    );
  }
}

class BulkLoadPageBody extends StatefulWidget {
  const BulkLoadPageBody({super.key});

  @override
  State<BulkLoadPageBody> createState() => _BulkLoadPageBodyState();
}

/// Leaving with a product half written asks first, whichever way (D50.2): the
/// back arrow, "Salir", closing the program and the dark bar. The products
/// already saved stay, so only what is in the form is at stake.
class _BulkLoadPageBodyState extends State<BulkLoadPageBody>
    with AsksBeforeLeaving {
  late final AppLifecycleListener _exit;
  bool _isAsking = false;

  @override
  int get leaveTab => AppShell.catalogTab;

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

  Future<AppExitResponse> _onExitRequested() async =>
      await mayLeave() ? AppExitResponse.exit : AppExitResponse.cancel;

  /// Whether the form may be dropped: asks when it holds something. A second
  /// request while it asks leaves the question as it is.
  @override
  Future<bool> mayLeave() async {
    if (_isAsking) return false;
    if (!context.read<QuickAddBloc>().hasWrittenInput) return true;
    _isAsking = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(CatalogStrings.bulkLoadExitConfirmTitle),
        content: const Text(CatalogStrings.bulkLoadExitConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(CatalogStrings.bulkLoadExit),
          ),
        ],
      ),
    );
    _isAsking = false;
    return confirmed ?? false;
  }

  Future<void> _leave() async {
    if (await mayLeave() && mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<QuickAddBloc, QuickAddState>(
      listenWhen: (previous, current) =>
          current is QuickAddReady &&
          previous is QuickAddReady &&
          current.undoToken != previous.undoToken,
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(CatalogStrings.bulkLoadUndone)),
        );
      },
      builder: (context, state) {
        final bloc = context.read<QuickAddBloc>();
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) async {
            if (didPop) return;
            await _leave();
          },
          child: Scaffold(
            appBar: AppBar(
              leading: BackButton(onPressed: _leave),
              title: const Text(CatalogStrings.bulkLoadTitle),
              actions: [
                if (state is QuickAddReady)
                  InfoChip(
                    label: state.sessionCount == 1
                        ? CatalogStrings.bulkLoadCounterOne
                        : AppStrings.replace(CatalogStrings.bulkLoadCounter, {
                            'count': '${state.sessionCount}',
                          }),
                    color: AppColors.success,
                    background: AppColors.successSurface,
                  ),
                AppSpacing.horizontalMd,
                OutlinedButton(
                  onPressed: _leave,
                  child: const Text(CatalogStrings.bulkLoadExit),
                ),
                AppSpacing.horizontalXl,
              ],
            ),
            // The entry on the left, what the session has added on the right
            // (ADR-0038): she sees the shelf she has covered without leaving
            // the field the scanner types into.
            body: switch (state) {
              QuickAddLoading() => const Center(
                child: Text(CatalogStrings.loading),
              ),
              QuickAddReady() => Padding(
                padding: AppSpacing.pagePadding,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Material(
                        color: AppColors.surface,
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppSpacing.borderRadiusLg,
                          side: BorderSide(color: AppColors.border),
                        ),
                        child: SingleChildScrollView(
                          padding: AppSpacing.paddingXl,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Expanded(
                                    child: Text(
                                      AppStrings.replace(
                                        CatalogStrings.bulkLoadEntryTitle,
                                        {'number': '${state.sessionCount + 1}'},
                                      ),
                                      style: AppTextStyles.cardTitle,
                                    ),
                                  ),
                                  const Text(
                                    CatalogStrings.bulkLoadEntryHint,
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                              ),
                              AppSpacing.verticalLg,
                              QuickAddForm(
                                state: state,
                                submitLabel: CatalogStrings.bulkLoadSubmit,
                                onBarcodeChanged: (value) => bloc.add(
                                  QuickAddEvent.barcodeChanged(value),
                                ),
                                onNameChanged: (value) =>
                                    bloc.add(QuickAddEvent.nameChanged(value)),
                                onCategorySelected: (value) => bloc.add(
                                  QuickAddEvent.categorySelected(value),
                                ),
                                onPriceChanged: (value) =>
                                    bloc.add(QuickAddEvent.priceChanged(value)),
                                onChillableToggled: (value) => bloc.add(
                                  QuickAddEvent.chillableToggled(value),
                                ),
                                onSurchargeChanged: (value) => bloc.add(
                                  QuickAddEvent.surchargeChanged(value),
                                ),
                                onSubmitted: () =>
                                    bloc.add(const QuickAddEvent.submitted()),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    AppSpacing.horizontalLg,
                    BulkLoadSessionList(
                      entries: state.sessionAdded,
                      canUndo: state.canUndo,
                      onUndo: () =>
                          bloc.add(const QuickAddEvent.undoRequested()),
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
