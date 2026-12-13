import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/centered_panel.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/presentation/bloc/sign_in_bloc.dart';
import 'package:licoreria_system/features/users/presentation/widgets/widgets.dart';

/// "¿Quién atiende?" — the first screen on every start, and after "Cambiar
/// usuario" (BR-111).
///
/// With no users at all it hands over to "Crear administrador". It never
/// navigates on success: the router sees the current user change and leaves.
class SignInPage extends StatelessWidget {
  const SignInPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<SignInBloc>()..add(const SignInEvent.opened()),
      child: const SignInPageBody(),
    );
  }
}

/// The screen without its `BlocProvider`, for widget tests.
class SignInPageBody extends StatelessWidget {
  const SignInPageBody({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<SignInBloc, SignInState>(
      listenWhen: (previous, current) =>
          current is SignInReady && current.users.isEmpty,
      listener: (context, state) => context.go('/setup'),
      child: Scaffold(
        body: BlocBuilder<SignInBloc, SignInState>(
          builder: (context, state) {
            final bloc = context.read<SignInBloc>();
            return switch (state) {
              SignInLoading() => const Center(
                child: Text(
                  UsersStrings.loading,
                  style: AppTextStyles.bodySecondary,
                ),
              ),
              SignInReady(:final users, selected: null) => CenteredPanel(
                title: UsersStrings.signInTitle,
                subtitle: UsersStrings.signInSubtitle,
                child: UserPicker(
                  users: users,
                  onPicked: (id) => bloc.add(SignInEvent.userPicked(id)),
                ),
              ),
              SignInReady(:final users, :final selected?) => CenteredPanel(
                title: UsersStrings.signInTitle,
                child: PinEntryPanel(
                  key: ValueKey(selected.id),
                  user: selected,
                  pinLength: SignInBloc.pinLength,
                  filled: state.pin.length,
                  isChecking: state.isChecking,
                  errorMessage: state.errorMessage,
                  onDigit: (digit) => bloc.add(SignInEvent.digitEntered(digit)),
                  onDelete: () => bloc.add(const SignInEvent.digitRemoved()),
                  onBack: users.length > 1
                      ? () => bloc.add(const SignInEvent.userCleared())
                      : null,
                  onForgotPin: selected.isAdmin
                      ? () => context.go('/recover')
                      : null,
                ),
              ),
            };
          },
        ),
      ),
    );
  }
}
