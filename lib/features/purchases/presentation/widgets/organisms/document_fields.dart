import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/choice_button.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_document_type.dart';
import 'package:licoreria_system/features/purchases/presentation/forms/purchase_labels.dart';

/// The supplier's document, optional: its type, and its number once a type
/// is chosen (F5 step 1). The field holds the 20 characters itself (BR-119).
class DocumentFields extends StatefulWidget {
  const DocumentFields({
    required this.type,
    required this.number,
    required this.onTypeChanged,
    required this.onNumberChanged,
    super.key,
  });

  final PurchaseDocumentType type;
  final String number;
  final ValueChanged<PurchaseDocumentType> onTypeChanged;
  final ValueChanged<String> onNumberChanged;

  @override
  State<DocumentFields> createState() => _DocumentFieldsState();
}

class _DocumentFieldsState extends State<DocumentFields> {
  late final _number = TextEditingController(text: widget.number);

  @override
  void didUpdateWidget(DocumentFields oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new purchase starts with no number.
    if (_number.text != widget.number) _number.text = widget.number;
  }

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: AppSpacing.sm,
      children: [
        const Text(PurchasesStrings.document, style: AppTextStyles.label),
        for (final type in PurchaseDocumentType.values)
          ChoiceButton(
            label: PurchaseLabels.documentType(type),
            isSelected: type == widget.type,
            onPressed: () => widget.onTypeChanged(type),
          ),
        AppSpacing.horizontalSm,
        Expanded(
          child: TextField(
            controller: _number,
            enabled: widget.type != PurchaseDocumentType.none,
            maxLength: TextLimits.documentNumber,
            buildCounter: TextLimits.counter,
            decoration: const InputDecoration(
              labelText: PurchasesStrings.documentNumber,
            ),
            onChanged: widget.onNumberChanged,
          ),
        ),
      ],
    );
  }
}
