import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_status.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_type.dart';
import 'package:licoreria_system/features/printing/presentation/widgets/molecules/print_job_row.dart';

import '../../../../../support/printing_fixtures.dart';

/// How a print in the queue reads.
void main() {
  test('should name the receipt it prints', () {
    expect(PrintJobRow.titleOf(buildPrintJob()), 'Ticket 000012');
    expect(
      PrintJobRow.titleOf(buildPrintJob(type: PrintJobType.reprint)),
      'Reimpresión del ticket 000012',
    );
  });

  test('should say how it stands', () {
    expect(PrintJobRow.statusOf(buildPrintJob()), 'En cola');
    expect(
      PrintJobRow.statusOf(buildPrintJob(attempts: 1)),
      'Reintentando (2 de 3)',
    );
    expect(
      PrintJobRow.statusOf(
        buildPrintJob(status: PrintJobStatus.failed, attempts: 3),
      ),
      'No se imprimió',
    );
  });
}
