import 'package:flutter/widgets.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';

/// One column of a report table: its header, its room and its side, the same
/// for the header and for every row.
class ReportColumn {
  /// Text, on the left. With no [width] it shares the room that is left.
  const ReportColumn.text(this.label, {this.width})
    : alignment = Alignment.centerLeft;

  /// A figure, on the right.
  const ReportColumn.figure(
    this.label, {
    double this.width = AppSpacing.reportColumnWidth,
  }) : alignment = Alignment.centerRight;

  final String label;
  final double? width;
  final Alignment alignment;
}
