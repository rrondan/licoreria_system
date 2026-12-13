import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/design_system/widgets/centered_panel.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/presentation/bloc/recover_pin_bloc.dart';
import 'package:licoreria_system/features/users/presentation/widgets/widgets.dart';

/// "Olvidé mi PIN" for the administrator — BR-116.
class RecoverPinPage extends StatelessWidget {
  const RecoverPinPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<RecoverPinBloc>(),
      child: const RecoverPinPageBody(),
    );
  }
}

/// The screen without its `BlocProvider`, for widget tests.
class RecoverPinPageBody extends StatelessWidget {
  const RecoverPinPageBody({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<RecoverPinBloc, RecoverPinState>(
        builder: (context, state) {
          final bloc = context.read<RecoverPinBloc>();
          return switch (state) {
            RecoverPinForm(:final isSaving, :final errorMessage) =>
              CenteredPanel(
                title: UsersStrings.recoverTitle,
                subtitle: UsersStrings.recoverSubtitle,
                child: RecoverPinFormFields(
                  isSaving: isSaving,
                  errorMessage: errorMessage,
                  onCancelled: () => context.go('/sign-in'),
                  onSubmitted: (code, pin, confirmation) => bloc.add(
                    RecoverPinEvent.submitted(
                      recoveryCode: code,
                      newPin: pin,
                      pinConfirmation: confirmation,
                    ),
                  ),
                ),
              ),
            RecoverPinCodeIssued(:final issued) => CenteredPanel(
              title: UsersStrings.recoveryCodeTitle,
              child: RecoveryCodePanel(
                code: issued.recoveryCode,
                onAcknowledged: () =>
                    bloc.add(const RecoverPinEvent.codeAcknowledged()),
              ),
            ),
          };
        },
      ),
    );
  }
}
