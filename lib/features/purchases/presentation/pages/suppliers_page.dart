import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/core/utils/submission.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/entities/supplier.dart';
import 'package:licoreria_system/features/purchases/presentation/bloc/suppliers_bloc.dart';
import 'package:licoreria_system/features/purchases/presentation/widgets/widgets.dart';

/// "Proveedores", the sub-screen of Compras — BR-127. The administrator's
/// alone (BR-113): the route sends anyone else to "Necesita al
/// administrador".
class SuppliersPage extends StatelessWidget {
  const SuppliersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<SuppliersBloc>()..add(const SuppliersEvent.started()),
      child: const SuppliersPageBody(),
    );
  }
}

/// The screen without its `BlocProvider`, for widget tests. One 760 px column
/// (ADR-0038), as the categories sub-screen of the catalog.
class SuppliersPageBody extends StatelessWidget {
  const SuppliersPageBody({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // Back to the purchase, which its tab kept as she left it.
        leading: BackButton(onPressed: () => context.go('/purchases')),
        title: const Text(PurchasesStrings.suppliers),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: AppSpacing.narrowPageWidth,
          child: Padding(
            padding: AppSpacing.pagePadding,
            child: BlocBuilder<SuppliersBloc, SuppliersState>(
              builder: (context, state) => switch (state) {
                SuppliersLoading() => const Center(
                  child: CircularProgressIndicator(),
                ),
                SuppliersFailed(:final message) => Center(
                  child: Text(message, style: AppTextStyles.error),
                ),
                final SuppliersReady ready => _Suppliers(state: ready),
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Suppliers extends StatefulWidget {
  const _Suppliers({required this.state});

  final SuppliersReady state;

  @override
  State<_Suppliers> createState() => _SuppliersState();
}

class _SuppliersState extends State<_Suppliers> {
  late final _search = TextEditingController(text: widget.state.query);

  SuppliersBloc get _bloc => context.read<SuppliersBloc>();

  @override
  void didUpdateWidget(_Suppliers oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Saving a supplier clears the search, so the one saved is listed.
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

  Future<void> _edit(Supplier? supplier) async {
    final name = await showSupplierDialog(
      context,
      supplier: supplier,
      onSubmit: (input) => _send(supplier?.id, input),
    );
    if (name == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppStrings.replace(PurchasesStrings.supplierSaved, {'name': name}),
        ),
      ),
    );
  }

  /// Sends what the dialog submitted and answers why it was refused, or
  /// `null`.
  Future<String?> _send(String? id, SupplierInput input) async {
    final bloc = _bloc;
    final settled = bloc.stream.settled(
      (state) => state is SuppliersReady && state.isSaving,
      orElse: () => bloc.state,
    );
    bloc.add(
      SuppliersEvent.supplierSubmitted(
        id: id,
        name: input.name,
        ruc: input.ruc,
        phone: input.phone,
        notes: input.notes,
      ),
    );
    final state = await settled;
    if (state == null) return AppStrings.notAnswered;
    return state is SuppliersReady ? state.errorMessage : null;
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final visible = state.visible;
    final count = state.suppliers.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                count == 1
                    ? PurchasesStrings.supplierCountOne
                    : AppStrings.replace(PurchasesStrings.supplierCountMany, {
                        'count': '$count',
                      }),
                style: AppTextStyles.cardTitle,
              ),
            ),
            OutlinedButton.icon(
              onPressed: state.isSaving ? null : () => _edit(null),
              icon: const Icon(Icons.add),
              label: const Text(PurchasesStrings.newSupplier),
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
            labelText: PurchasesStrings.supplierSearchLabel,
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (text) => _bloc.add(SuppliersEvent.queryChanged(text)),
        ),
        AppSpacing.verticalMd,
        Flexible(
          child: visible.isEmpty
              ? Padding(
                  padding: AppSpacing.paddingXl,
                  child: Text(
                    _whyEmpty(state),
                    style: AppTextStyles.bodySecondary,
                  ),
                )
              : Material(
                  color: AppColors.surface,
                  clipBehavior: Clip.antiAlias,
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppSpacing.borderRadiusLg,
                    side: BorderSide(color: AppColors.border),
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: visible.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (context, index) {
                      final supplier = visible[index];
                      return SupplierListRow(
                        key: ValueKey(supplier.id),
                        supplier: supplier,
                        onEdit: state.isSaving ? null : () => _edit(supplier),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  static String _whyEmpty(SuppliersReady state) {
    final query = state.query.trim();
    if (state.suppliers.isNotEmpty && query.isNotEmpty) {
      return AppStrings.replace(PurchasesStrings.noSupplierMatches, {
        'query': query,
      });
    }
    return PurchasesStrings.noSuppliers;
  }
}
