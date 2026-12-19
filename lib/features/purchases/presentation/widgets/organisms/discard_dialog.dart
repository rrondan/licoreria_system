import 'package:flutter/widgets.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/widgets/question_dialog.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';

/// "¿Descartar esta compra?" — asked before [lineCount] lines are lost.
/// True when she confirms.
Future<bool> showDiscardDialog(
  BuildContext context, {
  required int lineCount,
}) => showQuestionDialog(
  context,
  question: lineCount == 1
      ? PurchasesStrings.discardQuestionOne
      : AppStrings.replace(PurchasesStrings.discardQuestion, {
          'n': '$lineCount',
        }),
  back: PurchasesStrings.discardBack,
  confirm: PurchasesStrings.discardConfirm,
);
