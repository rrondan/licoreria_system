import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/boleta/boleta_book.dart';
import 'package:licoreria_system/core/boleta/boleta_rules.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/constants/boleta_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';

/// What is typed in [BoletaFields]. The dialog that shows them owns it.
class BoletaFieldsController {
  final series = TextEditingController();
  final number = TextEditingController();
  final idNumber = TextEditingController();
  final seriesFocus = FocusNode();
  final numberFocus = FocusNode();

  final idNumberFocus = FocusNode();

  /// The fields are shown to type in. Off while the next paper of the book is
  /// the one to record: the system knows its number, so she types nothing.
  bool isEditing = true;

  /// Takes the next paper of the [book]. With none recorded yet there is no
  /// next one, so she types the first.
  void suggest(BoletaBook? book) {
    isEditing = book?.nextNumber == null;
    series.text = book?.nextSeries ?? '';
    number.text = book?.nextNumber ?? '';
    // Its field may not be shown, and a DNI nobody sees must not be stored.
    idNumber.clear();
  }

  void fill(Boleta boleta) {
    isEditing = true;
    series.text = boleta.series;
    number.text = boleta.number;
    idNumber.text = boleta.customerIdNumber ?? '';
  }

  /// The number, selected so typing replaces the suggestion. Before the first
  /// Boleta there is no suggestion, so it starts at the series.
  void focusFirst() {
    if (series.text.isEmpty) {
      seriesFocus.requestFocus();
      return;
    }
    numberFocus.requestFocus();
    number.selection = TextSelection(
      baseOffset: 0,
      extentOffset: number.text.length,
    );
  }

  /// What was typed, as it is stored. Call after the form validates.
  Boleta get value => BoletaRules.normalized(
    series: series.text,
    number: number.text,
    idNumber: idNumber.text,
  );

  void dispose() {
    series.dispose();
    number.dispose();
    idNumber.dispose();
    seriesFocus.dispose();
    idNumberFocus.dispose();
    numberFocus.dispose();
  }
}

/// The Boleta to record: the next paper of the book, already filled in, with a
/// button to type another (decided 2026-12-11), or its fields.
///
/// Series, number and, for one sale, the customer's DNI — BR-41, BR-42. Goes
/// inside the `Form` of a dialog; each field says its own error (ADR-0039).
class BoletaFields extends StatefulWidget {
  const BoletaFields({
    required this.controller,
    this.idNumberRequiredOver,
    this.showsIdNumber = true,
    this.onSubmitted,
    super.key,
  });

  final BoletaFieldsController controller;

  /// Set when the total calls for the DNI: the threshold it went over.
  final int? idNumberRequiredOver;

  /// The day's consolidated Boleta is nobody's, so it has no DNI.
  final bool showsIdNumber;

  /// Enter in any field. Left out where the dialog already listens for Enter.
  final VoidCallback? onSubmitted;

  @override
  State<BoletaFields> createState() => _BoletaFieldsState();
}

class _BoletaFieldsState extends State<BoletaFields> {
  BoletaFieldsController get _controller => widget.controller;

  void _submitted(String _) => widget.onSubmitted?.call();

  void _edit() {
    setState(() => _controller.isEditing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.focusFirst();
    });
  }

  String? _idNumberError(String? text) {
    final threshold = widget.idNumberRequiredOver;
    if (threshold != null && (text ?? '').trim().isEmpty) {
      return AppStrings.replace(BoletaStrings.idNumberRequired, {
        'amount': Money.format(threshold),
      });
    }
    return BoletaRules.idNumberError(text);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.sm,
      children: [
        if (_controller.isEditing) _fields() else _next(),
        Text(
          _controller.isEditing
              ? BoletaStrings.typedHelp
              : BoletaStrings.nextHelp,
          style: AppTextStyles.caption,
        ),
      ],
    );
  }

  /// The paper the system already knows. Over S/ 700 the DNI is still asked
  /// for (BR-42).
  Widget _next() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.md,
      children: [
        Expanded(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.md,
            children: [
              Text(
                AppStrings.replace(BoletaStrings.next, {
                  'boleta': _controller.value.label,
                }),
                style: AppTextStyles.price,
              ),
              // Enter here opens the fields, even in a dialog that takes Enter
              // as its confirmation.
              CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.enter): _edit,
                  const SingleActivator(LogicalKeyboardKey.numpadEnter): _edit,
                },
                child: TextButton(
                  onPressed: _edit,
                  child: Text(
                    widget.showsIdNumber && widget.idNumberRequiredOver == null
                        ? BoletaStrings.changeWithId
                        : BoletaStrings.change,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (widget.idNumberRequiredOver != null) Expanded(child: _idNumber()),
      ],
    );
  }

  Widget _fields() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.md,
      children: [
        Expanded(
          child: TextFormField(
            controller: _controller.series,
            focusNode: _controller.seriesFocus,
            onFieldSubmitted: _submitted,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
              LengthLimitingTextInputFormatter(BoletaRules.maxSeriesLength),
            ],
            decoration: const InputDecoration(
              labelText: BoletaStrings.series,
              hintText: BoletaStrings.seriesHint,
              errorMaxLines: 2,
            ),
            validator: BoletaRules.seriesError,
          ),
        ),
        Expanded(
          flex: 2,
          child: TextFormField(
            controller: _controller.number,
            focusNode: _controller.numberFocus,
            onFieldSubmitted: _submitted,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(BoletaRules.maxNumberDigits),
            ],
            decoration: const InputDecoration(
              labelText: BoletaStrings.number,
              hintText: BoletaStrings.numberHint,
              errorMaxLines: 2,
            ),
            validator: BoletaRules.numberError,
          ),
        ),
        if (widget.showsIdNumber) Expanded(flex: 3, child: _idNumber()),
      ],
    );
  }

  Widget _idNumber() => TextFormField(
    controller: _controller.idNumber,
    focusNode: _controller.idNumberFocus,
    onFieldSubmitted: _submitted,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(BoletaRules.idNumberDigits),
    ],
    decoration: InputDecoration(
      labelText: widget.idNumberRequiredOver == null
          ? BoletaStrings.idNumberOptional
          : BoletaStrings.idNumber,
      errorMaxLines: 2,
    ),
    validator: _idNumberError,
  );
}
