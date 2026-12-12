import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/boleta/boleta_book.dart';
import 'package:licoreria_system/core/boleta/undocumented_sales.dart';

/// The thresholds the schema seeds (S/ 5 and S/ 700), and a book on its 46th
/// paper.
const BoletaBook testBoletaBook = BoletaBook(
  documentThreshold: 500,
  idNumberThreshold: 70000,
  nextSeries: '001',
  nextNumber: '000046',
);

const Boleta testBoleta = Boleta(
  series: '001',
  number: '000046',
  customerIdNumber: null,
);

const UndocumentedSales noUndocumentedSales = UndocumentedSales(
  threshold: 500,
  smallCount: 0,
  smallAmount: 0,
  largeCount: 0,
  largeAmount: 0,
);
