import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/on_hidden.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/features/store/constants/store_strings.dart';
import 'package:licoreria_system/features/store/presentation/bloc/store_bloc.dart';
import 'package:licoreria_system/features/store/presentation/widgets/widgets.dart';

/// "Datos de la tienda", for the administrator (BR-121): the same form as the
/// first-run setup, to correct what it captured. Reached from the user menu;
/// the router shows "Necesita al administrador" instead for an assistant.
class StoreSettingsPage extends StatelessWidget {
  const StoreSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<StoreBloc>()..add(const StoreEvent.started()),
      child: const StoreSettingsPageBody(),
    );
  }
}

/// The screen without its `BlocProvider`, for widget tests.
class StoreSettingsPageBody extends StatelessWidget {
  const StoreSettingsPageBody({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<StoreBloc>();
    void dismissMessage() => bloc.add(const StoreEvent.messageDismissed());
    return Scaffold(
      appBar: AppBar(title: const Text(StoreStrings.title)),
      body: OnHidden(
        onHidden: dismissMessage,
        child: BlocBuilder<StoreBloc, StoreState>(
          builder: (context, state) => Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: AppSpacing.narrowPageWidth,
              child: SingleChildScrollView(
                padding: AppSpacing.pagePadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      StoreStrings.settingsHelp,
                      style: AppTextStyles.bodySecondary,
                    ),
                    AppSpacing.verticalLg,
                    switch (state) {
                      StoreLoading() => const Text(
                        StoreStrings.loading,
                        style: AppTextStyles.bodySecondary,
                      ),
                      StoreFailed(:final message) => Text(
                        message,
                        style: AppTextStyles.error,
                      ),
                      StoreReady(
                        :final settings,
                        :final isSaving,
                        :final isSaved,
                        :final errorMessage,
                      ) =>
                        StoreForm(
                          settings: settings,
                          submitLabel: StoreStrings.save,
                          isSaving: isSaving,
                          errorMessage: errorMessage,
                          notice: isSaved ? StoreStrings.saved : null,
                          onEdited: dismissMessage,
                          onSubmitted: (store) =>
                              bloc.add(StoreEvent.submitted(store)),
                        ),
                    },
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
