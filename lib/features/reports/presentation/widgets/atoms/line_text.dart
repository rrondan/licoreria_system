import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';

/// A text of a table on one line, cut with "…" when it does not fit.
class LineText extends StatelessWidget {
  const LineText(this.text, {this.style = AppTextStyles.body, super.key});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: style, maxLines: 1, overflow: TextOverflow.ellipsis);
}
