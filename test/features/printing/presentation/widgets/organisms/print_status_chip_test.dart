import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/widgets/bar_alert_chip.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_status.dart';
import 'package:licoreria_system/features/printing/presentation/bloc/print_queue_bloc.dart';
import 'package:licoreria_system/features/printing/presentation/widgets/widgets.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../support/printing_fixtures.dart';
import '../../../../../support/widget_host.dart';

class _MockPrintQueueBloc extends MockBloc<PrintQueueEvent, PrintQueueState>
    implements PrintQueueBloc {}

/// The queue on the dark bar (decided 2026-12-11).
void main() {
  late _MockPrintQueueBloc bloc;

  final failed = buildPrintJob(
    status: PrintJobStatus.failed,
    attempts: 3,
    lastError: 'La impresora no tiene papel.',
  );

  setUp(() => bloc = _MockPrintQueueBloc());

  Future<void> pump(WidgetTester tester, PrintQueueState state) {
    when(() => bloc.state).thenReturn(state);
    return pumpHosted(
      tester,
      BlocProvider<PrintQueueBloc>.value(
        value: bloc,
        child: const Center(child: PrintStatusChip()),
      ),
    );
  }

  testWidgets('should show nothing while every receipt prints', (tester) async {
    await pump(tester, PrintQueueState.ready(jobs: [buildPrintJob()]));

    expect(find.byType(BarAlertChip), findsNothing);
  });

  testWidgets('BR-91: should say how many did not print', (tester) async {
    await pump(
      tester,
      PrintQueueState.ready(jobs: [failed, buildPrintJob(id: 2, attempts: 1)]),
    );

    expect(find.text('2 tickets sin imprimir'), findsOneWidget);
    expect(find.text(PrintingStrings.retry), findsOneWidget);
  });

  testWidgets('"Reintentar" should send the failed ones again', (tester) async {
    // Arrange
    await pump(tester, PrintQueueState.ready(jobs: [failed]));

    // Act
    await tester.tap(find.text(PrintingStrings.retry));

    // Assert
    verify(() => bloc.add(const PrintQueueEvent.retryRequested())).called(1);
  });

  testWidgets('the count should open the queue, each with why and '
      '"Descartar"', (tester) async {
    // Arrange
    await pump(tester, PrintQueueState.ready(jobs: [failed]));

    // Act
    await tester.tap(find.text(PrintingStrings.barOneUnprinted));
    await tester.pumpAndSettle();

    // Assert
    expect(find.text(PrintingStrings.queueTitle), findsOneWidget);
    expect(find.text('Ticket 000012'), findsOneWidget);
    expect(find.text('La impresora no tiene papel.'), findsOneWidget);
    await tester.tap(find.text(PrintingStrings.discard));
    verify(() => bloc.add(PrintQueueEvent.discardRequested(failed.id)))
        .called(1);
  });

  testWidgets('a queue that cannot be read stays in sight', (tester) async {
    await pump(
      tester,
      const PrintQueueState.failed(PrintingStrings.queueNotRead),
    );

    expect(find.text(PrintingStrings.queueNotRead), findsOneWidget);
  });
}
