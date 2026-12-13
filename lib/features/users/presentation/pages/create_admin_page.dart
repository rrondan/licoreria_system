import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/widgets/centered_panel.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/presentation/bloc/create_admin_bloc.dart';
import 'package:licoreria_system/features/users/presentation/widgets/widgets.dart';

/// The last two steps of the first-run setup (F10), shown while the system has
/// no users: "Crear administrador" and her recovery code.
class CreateAdminPage extends StatelessWidget {
  const CreateAdminPage({required this.onBack, super.key});

  /// Back to the store's data.
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<CreateAdminBloc>(),
      child: CreateAdminPageBody(onBack: onBack),
    );
  }
}

/// The screen without its `BlocProvider`, for widget tests.
class CreateAdminPageBody extends StatelessWidget {
  const CreateAdminPageBody({required this.onBack, super.key});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<CreateAdminBloc, CreateAdminState>(
        builder: (context, state) {
          final bloc = context.read<CreateAdminBloc>();
          return switch (state) {
            CreateAdminForm(:final isSaving, :final errorMessage) =>
              CenteredPanel(
                step: AppStrings.replace(AppStrings.setupStep, {'step': '2'}),
                title: UsersStrings.createAdminTitle,
                subtitle: UsersStrings.createAdminSubtitle,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CreateAdminFormFields(
                      isSaving: isSaving,
                      errorMessage: errorMessage,
                      onSubmitted: (name, pin, confirmation) => bloc.add(
                        CreateAdminEvent.submitted(
                          name: name,
                          pin: pin,
                          pinConfirmation: confirmation,
                        ),
                      ),
                    ),
                    AppSpacing.verticalSm,
                    TextButton(
                      onPressed: isSaving ? null : onBack,
                      child: const Text(AppStrings.back),
                    ),
                  ],
                ),
              ),
            CreateAdminCodeIssued(
              :final draft,
              :final isSaving,
              :final errorMessage,
            ) =>
              CenteredPanel(
                step: AppStrings.replace(AppStrings.setupStep, {'step': '3'}),
                title: UsersStrings.recoveryCodeTitle,
                child: RecoveryCodePanel(
                  code: draft.recoveryCode,
                  isSaving: isSaving,
                  errorMessage: errorMessage,
                  onAcknowledged: () =>
                      bloc.add(const CreateAdminEvent.codeAcknowledged()),
                ),
              ),
          };
        },
      ),
    );
  }
}
