import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/filter_pill.dart';
import 'package:licoreria_system/core/utils/day_label.dart';
import 'package:licoreria_system/features/reports/constants/reports_strings.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_period.dart';

/// "Día", "Semana", "Mes", the arrows and the name of the period shown.
class PeriodBar extends StatelessWidget {
  const PeriodBar({
    required this.period,
    required this.today,
    required this.onKindChosen,
    required this.onPrevious,
    required this.onNext,
    super.key,
  });

  final ReportPeriod period;
  final DateTime today;
  final ValueChanged<ReportPeriodKind> onKindChosen;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final kind in ReportPeriodKind.values) ...[
          FilterPill(
            label: _kindName(kind),
            isSelected: kind == period.kind,
            onPressed: () => onKindChosen(kind),
          ),
          AppSpacing.horizontalSm,
        ],
        AppSpacing.horizontalXl,
        IconButton(
          tooltip: ReportsStrings.previous,
          onPressed: onPrevious,
          icon: const Icon(Icons.chevron_left),
        ),
        AppSpacing.horizontalSm,
        Text(_label(period), style: AppTextStyles.cardTitle),
        AppSpacing.horizontalSm,
        IconButton(
          tooltip: ReportsStrings.next,
          // Nothing has been sold after today.
          onPressed: period.holds(today) ? null : onNext,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }

  static String _kindName(ReportPeriodKind kind) => switch (kind) {
    ReportPeriodKind.day => ReportsStrings.day,
    ReportPeriodKind.week => ReportsStrings.week,
    ReportPeriodKind.month => ReportsStrings.month,
  };

  static String _label(ReportPeriod period) => switch (period.kind) {
    ReportPeriodKind.day => DayLabel.long(period.firstDay),
    ReportPeriodKind.week => AppStrings.replace(ReportsStrings.weekLabel, {
      'first': DayLabel.short(period.firstDay),
      'last': DayLabel.short(period.lastDay),
    }),
    ReportPeriodKind.month => AppStrings.replace(ReportsStrings.monthLabel, {
      'month': AppStrings.months[period.firstDay.month - 1],
      'year': '${period.firstDay.year}',
    }),
  };
}
