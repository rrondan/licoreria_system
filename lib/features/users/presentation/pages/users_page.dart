import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/presentation/bloc/users_bloc.dart';
import 'package:licoreria_system/features/users/presentation/widgets/widgets.dart';

/// The administrator's users — ADR-0036. Reached from the user menu; the router
/// shows "Necesita al administrador" instead for an assistant (BR-113).
class UsersPage extends StatelessWidget {
  const UsersPage({required this.currentUserId, super.key});

  /// Whose row says "(tú)" and offers no "Desactivar".
  final String? currentUserId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<UsersBloc>()..add(const UsersEvent.opened()),
      child: UsersPageBody(currentUserId: currentUserId),
    );
  }
}

/// The screen without its `BlocProvider`, for widget tests.
class UsersPageBody extends StatelessWidget {
  const UsersPageBody({required this.currentUserId, super.key});

  final String? currentUserId;

  Future<void> _addAssistant(BuildContext context) async {
    final bloc = context.read<UsersBloc>();
    final result = await showPinFormDialog(
      context,
      title: UsersStrings.addAssistantTitle,
      help: UsersStrings.addAssistantHelp,
      asksName: true,
    );
    if (result == null) return;
    bloc.add(UsersEvent.assistantAdded(name: result.name, pin: result.pin));
  }

  Future<void> _changePin(
    BuildContext context,
    String userId,
    String name,
  ) async {
    final bloc = context.read<UsersBloc>();
    final result = await showPinFormDialog(
      context,
      title: AppStrings.replace(UsersStrings.changePinTitle, {'name': name}),
      asksName: false,
    );
    if (result == null) return;
    bloc.add(UsersEvent.pinChanged(userId: userId, pin: result.pin));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(UsersStrings.usersTitle),
        actions: [
          FilledButton.icon(
            onPressed: () => _addAssistant(context),
            icon: const Icon(Icons.person_add_alt),
            label: const Text(UsersStrings.addAssistant),
          ),
          AppSpacing.horizontalXl,
        ],
      ),
      body: BlocBuilder<UsersBloc, UsersState>(
        builder: (context, state) {
          final bloc = context.read<UsersBloc>();
          return switch (state) {
            UsersLoading() => const Center(
              child: Text(
                UsersStrings.loading,
                style: AppTextStyles.bodySecondary,
              ),
            ),
            UsersReady(:final users, :final errorMessage, :final notice) =>
              Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: AppSpacing.narrowPageWidth,
                  child: ListView(
                    padding: AppSpacing.pagePadding,
                    children: [
                      if (errorMessage != null) ...[
                        Text(errorMessage, style: AppTextStyles.error),
                        AppSpacing.verticalMd,
                      ] else if (notice != null) ...[
                        Text(notice, style: AppTextStyles.bodySecondary),
                        AppSpacing.verticalMd,
                      ],
                      for (final user in users) ...[
                        UserRow(
                          key: ValueKey(user.id),
                          user: user,
                          isSelf: user.id == currentUserId,
                          onChangePin: () =>
                              _changePin(context, user.id, user.name),
                          onActiveToggled: (isActive) => bloc.add(
                            UsersEvent.activeToggled(
                              userId: user.id,
                              isActive: isActive,
                            ),
                          ),
                        ),
                        const Divider(),
                      ],
                    ],
                  ),
                ),
              ),
          };
        },
      ),
    );
  }
}
