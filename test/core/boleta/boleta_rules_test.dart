import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/boleta/boleta_rules.dart';
import 'package:licoreria_system/core/boleta/undocumented_sales.dart';
import 'package:licoreria_system/core/constants/boleta_strings.dart';

import '../../support/boleta_fixtures.dart';

void main() {
  group('BoletaRules — BR-41', () {
    test('should accept a series of 1 to 4 letters or digits', () {
      for (final ok in ['1', '001', 'b001', ' EB01 ']) {
        expect(BoletaRules.seriesError(ok), isNull, reason: ok);
      }
      for (final bad in [null, '', '  ', '00001', '0-1', 'ñ01']) {
        expect(
          BoletaRules.seriesError(bad),
          BoletaStrings.seriesInvalid,
          reason: '$bad',
        );
      }
    });

    test('should accept a number of 1 to 8 digits that is not zero', () {
      for (final ok in ['1', '000046', '12345678']) {
        expect(BoletaRules.numberError(ok), isNull, reason: ok);
      }
      for (final bad in [null, '', '0', '0000', '123456789', '4a', '-4']) {
        expect(
          BoletaRules.numberError(bad),
          BoletaStrings.numberInvalid,
          reason: '$bad',
        );
      }
    });

    test('BR-42: a DNI has 8 digits, and blank is left to the total', () {
      for (final ok in [null, '', ' ', '01234567']) {
        expect(BoletaRules.idNumberError(ok), isNull, reason: '$ok');
      }
      for (final bad in ['1234567', '123456789', '1234567a']) {
        expect(
          BoletaRules.idNumberError(bad),
          BoletaStrings.idNumberInvalid,
          reason: bad,
        );
      }
    });

    test('should store the same paper the same way however it is typed', () {
      // Act
      final typed = [
        for (final number in ['46', '000046', '00000046'])
          BoletaRules.normalized(
            series: ' 001 ',
            number: number,
            idNumber: ' ',
          ),
      ];

      // Assert
      expect(typed.toSet(), {testBoleta});
      expect(typed.first.label, '001-000046');
      expect(
        BoletaRules.normalized(
          series: 'b1',
          number: '12345678',
          idNumber: '01234567',
        ).label,
        'B1-12345678',
      );
    });
  });

  test('BR-43: a sale of exactly S/ 5.00 goes on the consolidated Boleta, '
      'S/ 5.01 does not', () {
    // Act
    final sales = UndocumentedSales.of([100, 500, 501, 3200], threshold: 500);

    // Assert
    expect(
      sales,
      const UndocumentedSales(
        threshold: 500,
        smallCount: 2,
        smallAmount: 600,
        largeCount: 2,
        largeAmount: 3701,
      ),
    );
    expect(testBoletaBook.callsForBoleta(500), isFalse);
    expect(testBoletaBook.callsForBoleta(501), isTrue);
    expect(testBoletaBook.requiresIdNumber(70000), isFalse);
    expect(testBoletaBook.requiresIdNumber(70001), isTrue);
    expect(noUndocumentedSales.callsForConsolidated, isFalse);
  });
}
