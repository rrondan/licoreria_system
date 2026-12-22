import 'package:flutter/material.dart';
import 'package:licoreria_system/features/reports/presentation/widgets/atoms/line_text.dart';

/// A reason on one line, and whole under the pointer: it can be 200 characters
/// long.
class ReasonText extends StatelessWidget {
  const ReasonText(this.reason, {super.key});

  final String reason;

  @override
  Widget build(BuildContext context) =>
      Tooltip(message: reason, child: LineText(reason));
}
