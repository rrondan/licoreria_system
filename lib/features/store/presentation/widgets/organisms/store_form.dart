import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/forms/validated_submit.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/choice_button.dart';
import 'package:licoreria_system/core/ruc/ruc_rules.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/store/constants/store_strings.dart';
import 'package:licoreria_system/features/store/domain/entities/nrus_category.dart';
import 'package:licoreria_system/features/store/domain/entities/store.dart';
import 'package:licoreria_system/features/store/domain/entities/store_settings.dart';
import 'package:licoreria_system/features/store/domain/usecases/store_input_rules.dart';
import 'package:licoreria_system/features/store/presentation/forms/store_field_validators.dart';

/// The store's data — BR-121: the first step of the first-run setup, and the
/// "Datos de la tienda" screen. Each field's error is under it (ADR-0039).
class StoreForm extends StatefulWidget {
  const StoreForm({
    required this.settings,
    required this.submitLabel,
    required this.isSaving,
    required this.onSubmitted,
    this.onEdited,
    this.errorMessage,
    this.notice,
    super.key,
  });

  /// What the fields start with. What she types is not replaced when it
  /// changes; only whether the cutoff can be moved follows it.
  final StoreSettings settings;
  final String submitLabel;
  final bool isSaving;
  final ValueChanged<Store> onSubmitted;

  /// She changed a field.
  final VoidCallback? onEdited;
  final String? errorMessage;
  final String? notice;

  @override
  State<StoreForm> createState() => _StoreFormState();
}

class _StoreFormState extends State<StoreForm> {
  final _formKey = GlobalKey<FormState>();

  late final Store? _initial = widget.settings.store;
  late final _tradeName = TextEditingController(text: _initial?.tradeName);
  late final _ruc = TextEditingController(text: _initial?.ruc);
  late final _address = TextEditingController(text: _initial?.address);
  late final _phone = TextEditingController(text: _initial?.phone);
  late final _footer = TextEditingController(text: _initial?.receiptFooter);
  late NrusCategory? _category = _initial?.nrusCategory;
  late int _cutoff = widget.settings.cutoffHour;

  @override
  void dispose() {
    _tradeName.dispose();
    _ruc.dispose();
    _address.dispose();
    _phone.dispose();
    _footer.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.isSaving) return;
    if (!_formKey.currentState!.validateAndFocusFirstError()) return;
    widget.onSubmitted(
      Store(
        tradeName: _tradeName.text,
        ruc: _ruc.text,
        address: _address.text,
        phone: _phone.text,
        nrusCategory: _category!,
        cutoffHour: widget.settings.canChangeCutoff
            ? _cutoff
            : widget.settings.cutoffHour,
        receiptFooter: _footer.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      onChanged: widget.onEdited,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _pair(
            TextFormField(
              controller: _tradeName,
              autofocus: true,
              maxLength: TextLimits.name,
              buildCounter: TextLimits.counter,
              decoration: const InputDecoration(
                labelText: StoreStrings.tradeNameLabel,
                hintText: StoreStrings.tradeNameHint,
              ),
              validator: StoreFieldValidators.tradeName,
              onFieldSubmitted: (_) => _submit(),
            ),
            TextFormField(
              controller: _ruc,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(RucRules.length),
              ],
              decoration: const InputDecoration(
                labelText: StoreStrings.rucLabel,
                hintText: StoreStrings.rucHint,
              ),
              validator: StoreFieldValidators.ruc,
              onFieldSubmitted: (_) => _submit(),
            ),
          ),
          AppSpacing.verticalMd,
          _pair(
            TextFormField(
              controller: _address,
              maxLength: TextLimits.address,
              buildCounter: TextLimits.counter,
              decoration: const InputDecoration(
                labelText: StoreStrings.addressLabel,
              ),
              validator: StoreFieldValidators.address,
              onFieldSubmitted: (_) => _submit(),
            ),
            TextFormField(
              controller: _phone,
              maxLength: TextLimits.phone,
              buildCounter: TextLimits.counter,
              decoration: const InputDecoration(
                labelText: StoreStrings.phoneLabel,
              ),
              onFieldSubmitted: (_) => _submit(),
            ),
          ),
          AppSpacing.verticalLg,
          _categoryField(),
          AppSpacing.verticalLg,
          _cutoffField(),
          AppSpacing.verticalMd,
          TextFormField(
            controller: _footer,
            minLines: 1,
            maxLines: 3,
            maxLength: TextLimits.receiptFooter,
            buildCounter: TextLimits.counter,
            decoration: const InputDecoration(
              labelText: StoreStrings.footerLabel,
              hintText: StoreStrings.footerHint,
            ),
          ),
          if (widget.errorMessage case final message?) ...[
            AppSpacing.verticalMd,
            Text(message, style: AppTextStyles.error),
          ] else if (widget.notice case final notice?) ...[
            AppSpacing.verticalMd,
            Text(notice, style: AppTextStyles.bodySecondary),
          ],
          AppSpacing.verticalXl,
          FilledButton(
            onPressed: widget.isSaving ? null : _submit,
            child: Text(
              widget.isSaving ? StoreStrings.saving : widget.submitLabel,
            ),
          ),
        ],
      ),
    );
  }

  static Widget _pair(Widget left, Widget right) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(flex: 3, child: left),
      AppSpacing.horizontalMd,
      Expanded(flex: 2, child: right),
    ],
  );

  Widget _categoryField() => FormField<NrusCategory>(
    initialValue: _category,
    validator: StoreFieldValidators.category,
    builder: (field) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(StoreStrings.categoryLabel, style: AppTextStyles.label),
        AppSpacing.verticalSm,
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final category in NrusCategory.values)
              ChoiceButton(
                label: AppStrings.replace(StoreStrings.categoryOption, {
                  'category': category.code,
                  'limit': Money.format(widget.settings.limitOf(category)),
                }),
                isSelected: category == field.value,
                onPressed: () {
                  _category = category;
                  field.didChange(category);
                },
              ),
          ],
        ),
        if (field.errorText case final error?) ...[
          AppSpacing.verticalXs,
          Text(error, style: AppTextStyles.error),
        ],
      ],
    ),
  );

  /// Locked after the first cash session (BR-11): it shows what is in force.
  Widget _cutoffField() {
    final canChange = widget.settings.canChangeCutoff;
    return DropdownButtonFormField<int>(
      key: ValueKey(canChange),
      initialValue: canChange ? _cutoff : widget.settings.cutoffHour,
      decoration: InputDecoration(
        labelText: StoreStrings.cutoffLabel,
        helperText: canChange
            ? StoreStrings.cutoffHelp
            : StoreStrings.cutoffLocked,
      ),
      items: [
        for (final minutes in StoreInputRules.cutoffOptions)
          DropdownMenuItem(
            value: minutes,
            child: Text(
              AppStrings.replace(StoreStrings.cutoffOption, {
                'hour': '${minutes ~/ Duration.minutesPerHour}',
              }),
            ),
          ),
      ],
      onChanged: canChange
          ? (minutes) {
              if (minutes != null) _cutoff = minutes;
            }
          : null,
    );
  }
}
