import 'package:licoreria_system/core/printing/receipt_printing.dart';
import 'package:licoreria_system/features/printing/domain/repositories/print_queue_repository.dart';
import 'package:licoreria_system/features/printing/domain/repositories/printer_repository.dart';
import 'package:mocktail/mocktail.dart';

class MockReceiptPrinting extends Mock implements ReceiptPrinting {}

class MockPrintQueueRepository extends Mock implements PrintQueueRepository {}

class MockPrinterRepository extends Mock implements PrinterRepository {}
