import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/presentation/bloc/create_admin_bloc.dart';
import 'package:licoreria_system/features/users/presentation/widgets/widgets.dart';

/// "Crear administrador" — shown when the system has no users (decided
/// 2026-12-09). Phase 3's first-run wizard absorbs it as one of its steps.
class CreateAdminPage extends StatelessWidget {
  const CreateAdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<CreateAdminBloc>(),
      child: const CreateAdminPageBody(),
    );
  }
}

/// The screen without its `BlocProvider`, for widget tests.
class CreateAdminPageBody extends StatelessWidget {
  const CreateAdminPageBody({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<CreateAdminBloc, CreateAdminState>(
        builder: (context, state) {
          final bloc = context.read<CreateAdminBloc>();
          return switch (state) {
            CreateAdminForm(:final isSaving, :final errorMessage) =>
              CredentialPanel(
                title: UsersStrings.createAdminTitle,
                subtitle: UsersStrings.createAdminSubtitle,
                child: CreateAdminFormFields(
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
              ),
            CreateAdminCodeIssued(:final issued) => CredentialPanel(
              title: UsersStrings.recoveryCodeTitle,
              child: RecoveryCodePanel(
                code: issued.recoveryCode,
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
