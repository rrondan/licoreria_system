import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/amount_field.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/customers/constants/customers_strings.dart';
import 'package:licoreria_system/features/customers/domain/entities/customer.dart';
import 'package:licoreria_system/features/customers/presentation/forms/customer_field_validators.dart';
import 'package:licoreria_system/features/customers/presentation/widgets/organisms/submit_dialog.dart';

/// What she filled in about a customer. [creditLimit] in céntimos, `0` for
/// none.
typedef CustomerInput = ({
  String name,
  String phone,
  bool tabEnabled,
  int creditLimit,
  String notes,
});

/// Registers a customer, or edits [customer] — BR-80, BR-82.
Future<void> showCustomerDialog(
  BuildContext context, {
  required Future<SubmitRefusal?> Function(CustomerInput) onSubmit,
  Customer? customer,
}) => showDialog(
  context: context,
  barrierDismissible: false,
  builder: (_) => _CustomerDialog(customer: customer, onSubmit: onSubmit),
);

class _CustomerDialog extends StatefulWidget {
  const _CustomerDialog({required this.customer, required this.onSubmit});

  final Customer? customer;
  final Future<SubmitRefusal?> Function(CustomerInput) onSubmit;

  @override
  State<_CustomerDialog> createState() => _CustomerDialogState();
}

class _CustomerDialogState extends State<_CustomerDialog> {
  late final _name = TextEditingController(text: widget.customer?.name);
  late final _phone = TextEditingController(text: widget.customer?.phone);
  late final _notes = TextEditingController(text: widget.customer?.notes);
  late final _limit = TextEditingController(
    text: switch (widget.customer?.creditLimit) {
      null || 0 => '',
      final limit => Money.formatForInput(limit),
    },
  );

  /// On for a new one: the tab is what customers are registered for.
  late bool _tabEnabled = widget.customer?.tabEnabled ?? true;

  /// Empty is none (BR-82). With the tab off nothing checks the field: what
  /// cannot be read there leaves the limit there was.
  int get _creditLimit => _limit.text.trim().isEmpty
      ? 0
      : Money.parse(_limit.text) ?? widget.customer?.creditLimit ?? 0;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _notes.dispose();
    _limit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SubmitDialog(
      title: widget.customer == null
          ? CustomersStrings.createTitle
          : CustomersStrings.editTitle,
      confirmLabel: CustomersStrings.save,
      onSubmit: ({required confirmed}) => widget.onSubmit((
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        tabEnabled: _tabEnabled,
        creditLimit: _creditLimit,
        notes: _notes.text.trim(),
      )),
      children: [
        TextFormField(
          controller: _name,
          autofocus: true,
          maxLength: TextLimits.name,
          buildCounter: TextLimits.counter,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: CustomersStrings.nameLabel,
          ),
          validator: CustomerFieldValidators.name,
        ),
        AppSpacing.verticalMd,
        TextFormField(
          controller: _phone,
          maxLength: TextLimits.phone,
          buildCounter: TextLimits.counter,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: CustomersStrings.phoneLabel,
          ),
        ),
        AppSpacing.verticalMd,
        TextFormField(
          controller: _notes,
          maxLength: TextLimits.reason,
          buildCounter: TextLimits.counter,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: CustomersStrings.notesLabel,
            hintText: CustomersStrings.notesHint,
          ),
        ),
        AppSpacing.verticalSm,
        // The dialog's Enter saves. On the switch it has to turn it, as in the
        // payment dialog: otherwise the tab she meant to take away stays on.
        Shortcuts(
          shortcuts: const {
            SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
            SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
          },
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(CustomersStrings.tabEnabledLabel),
            value: _tabEnabled,
            onChanged: (value) => setState(() => _tabEnabled = value),
          ),
        ),
        // Kept while hidden: turning the tab off and on loses nothing.
        if (_tabEnabled) ...[
          AppSpacing.verticalXs,
          AmountField(
            controller: _limit,
            label: CustomersStrings.limitLabel,
            validator: CustomerFieldValidators.creditLimit,
          ),
          AppSpacing.verticalSm,
          ListenableBuilder(
            listenable: _limit,
            builder: (_, _) => _LimitNote(text: _limit.text),
          ),
        ],
      ],
    );
  }
}

/// What the limit in the field means, as she types it (BR-82): an empty one
/// looked like something left to fill in, not like "no limit".
class _LimitNote extends StatelessWidget {
  const _LimitNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final limit = text.trim().isEmpty ? 0 : Money.parse(text);
    // Not a limit yet: the field says what is wrong with it.
    if (limit == null) return const SizedBox.shrink();
    return Container(
      padding: AppSpacing.paddingMd,
      decoration: const BoxDecoration(
        color: AppColors.infoSurface,
        borderRadius: AppSpacing.borderRadiusMd,
      ),
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          const Icon(Icons.info_outline, color: AppColors.info),
          Expanded(
            child: Text(
              limit == 0
                  ? CustomersStrings.noLimitNote
                  : AppStrings.replace(CustomersStrings.limitNote, {
                      'limit': Money.format(limit),
                    }),
              style: AppTextStyles.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
