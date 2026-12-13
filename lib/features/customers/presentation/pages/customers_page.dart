import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/on_hidden.dart';
import 'package:licoreria_system/core/design_system/widgets/selection_list.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/core/utils/submission.dart';
import 'package:licoreria_system/features/customers/constants/customers_strings.dart';
import 'package:licoreria_system/features/customers/domain/entities/customer.dart';
import 'package:licoreria_system/features/customers/domain/entities/tab_movement.dart';
import 'package:licoreria_system/features/customers/presentation/bloc/customers_bloc.dart';
import 'package:licoreria_system/features/customers/presentation/forms/customer_labels.dart';
import 'package:licoreria_system/features/customers/presentation/widgets/widgets.dart';

/// "Clientes" — F9: who buys on the tab, what each one owes, their history,
/// and taking a payment. Registering and editing customers is the
/// administrator's (BR-80).
class CustomersPage extends StatelessWidget {
  const CustomersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<CustomersBloc>()..add(const CustomersEvent.started()),
      child: const CustomersPageBody(),
    );
  }
}

/// The screen without its `BlocProvider`, for widget tests.
class CustomersPageBody extends StatelessWidget {
  const CustomersPageBody({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // No bar of its own: the shell's dark bar names the tab (ADR-0013).
      body: OnHidden(
        onHidden: () => context.read<CustomersBloc>().add(
          const CustomersEvent.messageDismissed(),
        ),
        child: BlocBuilder<CustomersBloc, CustomersState>(
          builder: (context, state) => switch (state) {
            CustomersLoading() => const SizedBox.shrink(),
            CustomersFailed(:final message) => Center(
              child: Text(message, style: AppTextStyles.error),
            ),
            final CustomersReady ready => _Customers(state: ready),
          },
        ),
      ),
    );
  }
}

class _Customers extends StatefulWidget {
  const _Customers({required this.state});

  final CustomersReady state;

  @override
  State<_Customers> createState() => _CustomersState();
}

class _CustomersState extends State<_Customers> {
  late final _search = TextEditingController(text: widget.state.query);

  CustomersBloc get _bloc => context.read<CustomersBloc>();

  @override
  void didUpdateWidget(_Customers oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Saving a customer clears the search, so the one saved is listed.
    if (oldWidget.state.query != widget.state.query &&
        _search.text != widget.state.query) {
      _search.text = widget.state.query;
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Sends what a dialog submitted and answers why it was refused, or `null`.
  Future<SubmitRefusal?> _send(CustomersEvent event) async {
    final bloc = _bloc;
    final settled = bloc.stream.settled(
      (state) => state is CustomersReady && state.isSaving,
      orElse: () => bloc.state,
    );
    bloc.add(event);
    final state = await settled;
    if (state == null) {
      return (message: AppStrings.notAnswered, mayConfirm: false);
    }
    if (state is! CustomersReady) return null;
    final message = state.errorMessage;
    if (message == null) return null;
    // The dialog says it, so it leaves the screen behind.
    bloc.add(const CustomersEvent.messageDismissed());
    return (message: message, mayConfirm: state.mayConfirmOverdraw);
  }

  Future<void> _edit(Customer? customer) => showCustomerDialog(
    context,
    customer: customer,
    onSubmit: (input) => _send(
      CustomersEvent.customerSubmitted(
        id: customer?.id,
        name: input.name,
        phone: input.phone,
        tabEnabled: input.tabEnabled,
        creditLimit: input.creditLimit,
        notes: input.notes,
      ),
    ),
  );

  Future<void> _pay(Customer customer) => showTabPaymentDialog(
    context,
    customer: customer,
    onSubmit: ({required amount, required method}) => _send(
      CustomersEvent.paymentSubmitted(
        customer: customer,
        amount: amount,
        method: method,
      ),
    ),
  );

  Future<void> _priorDebt(Customer customer) => showPriorDebtDialog(
    context,
    customer: customer,
    onSubmit: ({required amount, required notes}) => _send(
      CustomersEvent.priorDebtSubmitted(
        customer: customer,
        amount: amount,
        notes: notes,
      ),
    ),
  );

  Future<void> _void(Customer customer, TabMovement movement) =>
      showVoidTabMovementDialog(
        context,
        customer: customer,
        movement: movement,
        onSubmit: ({required reason, required allowOverdraw}) => _send(
          CustomersEvent.voidSubmitted(
            movementId: movement.id,
            reason: reason,
            allowOverdraw: allowOverdraw,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final customers = state.visibleCustomers;
    final selected = state.selected;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
            _bloc.add(const CustomersEvent.selectionMoved(1)),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
            _bloc.add(const CustomersEvent.selectionMoved(-1)),
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(padding: AppSpacing.pagePadding, child: _header(state)),
                const Divider(),
                Expanded(
                  child: customers.isEmpty
                      ? Padding(
                          padding: AppSpacing.pagePadding,
                          child: Text(
                            _whyEmpty(state),
                            style: AppTextStyles.bodySecondary,
                          ),
                        )
                      : SelectionList(
                          ids: [for (final c in customers) c.id],
                          selectedId: selected?.id,
                          placedBy: (state.query, selected?.name),
                          itemBuilder: (index) {
                            final customer = customers[index];
                            return CustomerListRow(
                              customer: customer,
                              isSelected: customer.id == selected?.id,
                              onTap: () => _bloc.add(
                                CustomersEvent.customerSelected(customer.id),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
          CustomerDetailPane(
            customer: selected,
            movements: state.movements,
            mayManage: state.mayManage,
            whyNoPayment: state.whyNoPayment,
            canVoid: state.canVoid,
            whyCannotVoid: state.whyCannotVoid,
            isSaving: state.isSaving,
            onPayment: () {
              if (selected != null) _pay(selected);
            },
            onEdit: () {
              if (selected != null) _edit(selected);
            },
            onPriorDebt: () {
              if (selected != null) _priorDebt(selected);
            },
            onVoid: (movement) {
              if (selected != null) _void(selected, movement);
            },
          ),
        ],
      ),
    );
  }

  Widget _header(CustomersReady state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    CustomersStrings.title,
                    style: AppTextStyles.pageTitle,
                  ),
                  AppSpacing.verticalXxs,
                  Text(
                    CustomerLabels.summary(
                      count: state.customers.length,
                      totalOwed: state.totalOwed,
                    ),
                    style: AppTextStyles.bodySecondary,
                  ),
                ],
              ),
            ),
            if (state.mayManage)
              OutlinedButton.icon(
                onPressed: state.isSaving ? null : () => _edit(null),
                icon: const Icon(Icons.person_add_alt),
                label: const Text(CustomersStrings.create),
              ),
          ],
        ),
        AppSpacing.verticalMd,
        TextField(
          controller: _search,
          autofocus: true,
          maxLength: TextLimits.name,
          buildCounter: TextLimits.counter,
          decoration: const InputDecoration(
            labelText: CustomersStrings.searchLabel,
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (text) => _bloc.add(CustomersEvent.queryChanged(text)),
        ),
        if (state.errorMessage case final message?) ...[
          AppSpacing.verticalMd,
          Text(message, style: AppTextStyles.error),
        ] else if (state.notice case final notice?) ...[
          AppSpacing.verticalMd,
          Text(
            notice,
            style: AppTextStyles.body.copyWith(color: AppColors.success),
          ),
        ],
      ],
    );
  }

  static String _whyEmpty(CustomersReady state) {
    final query = state.query.trim();
    if (state.customers.isNotEmpty && query.isNotEmpty) {
      return AppStrings.replace(CustomersStrings.noMatches, {'query': query});
    }
    return state.mayManage
        ? CustomersStrings.noCustomers
        : CustomersStrings.noCustomersAssistant;
  }
}
