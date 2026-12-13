import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/centered_panel.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/features/store/constants/store_strings.dart';
import 'package:licoreria_system/features/store/presentation/bloc/store_bloc.dart';
import 'package:licoreria_system/features/store/presentation/widgets/widgets.dart';

/// The store's data while there is none — F10, BR-121.
///
/// The first step of the first-run setup, before there is any user. Also what
/// the administrator finds on signing in if the store was never captured: then
/// it is not a step, and [onSwitchUser] is the way out, because the assistant
/// can sell without it.
class StoreSetupPage extends StatelessWidget {
  const StoreSetupPage({
    required this.onSaved,
    required this.onSwitchUser,
    super.key,
  });

  final VoidCallback onSaved;

  /// `null` on the first run, when nobody is signed in.
  final VoidCallback? onSwitchUser;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<StoreBloc>()..add(const StoreEvent.started()),
      child: StoreSetupPageBody(onSaved: onSaved, onSwitchUser: onSwitchUser),
    );
  }
}

/// The screen without its `BlocProvider`, for widget tests.
class StoreSetupPageBody extends StatelessWidget {
  const StoreSetupPageBody({
    required this.onSaved,
    required this.onSwitchUser,
    super.key,
  });

  final VoidCallback onSaved;
  final VoidCallback? onSwitchUser;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<StoreBloc>();
    final isFirstRun = onSwitchUser == null;
    return Scaffold(
      body: BlocConsumer<StoreBloc, StoreState>(
        listenWhen: (previous, current) =>
            current is StoreReady &&
            current.isSaved &&
            !(previous is StoreReady && previous.isSaved),
        listener: (_, _) => onSaved(),
        builder: (context, state) => CenteredPanel(
          step: isFirstRun
              ? AppStrings.replace(AppStrings.setupStep, {'step': '1'})
              : null,
          title: StoreStrings.title,
          subtitle: isFirstRun
              ? StoreStrings.setupSubtitle
              : StoreStrings.missingSubtitle,
          width: AppSpacing.narrowPageWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
                  :final errorMessage,
                ) =>
                  StoreForm(
                    settings: settings,
                    submitLabel: StoreStrings.next,
                    isSaving: isSaving,
                    errorMessage: errorMessage,
                    onSubmitted: (store) =>
                        bloc.add(StoreEvent.submitted(store)),
                  ),
              },
              if (onSwitchUser != null) ...[
                AppSpacing.verticalSm,
                TextButton(
                  onPressed: onSwitchUser,
                  child: const Text(AppStrings.switchUser),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
