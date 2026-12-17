import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:licoreria_system/features/printing/data/renderers/esc_pos_receipt_renderer.dart';
import 'package:licoreria_system/features/printing/domain/entities/closing_summary.dart';
import 'package:licoreria_system/features/printing/domain/entities/receipt.dart';

import '../../../../support/boleta_fixtures.dart';
import '../../../../support/printing_fixtures.dart';

/// The closing summary as bytes — BR-74, `docs/hardware/escpos-printer.md`,
/// "Closing summary layout".
void main() {
  const renderer = EscPosReceiptRenderer();

  List<String> linesOf(ClosingSummary summary) =>
      printedLines(renderer.renderClosingSummary(summary));

  test('should print the template, line by line', () {
    // Act
    final lines = linesOf(buildClosingSummary());

    // Assert
    expect(
      lines.map((line) => line.trimRight()).join('\n').trim(),
      '''
================================================
CIERRE DE CAJA
================================================
Dia operativo: 10/12/2026
Abierta 10/12/2026 10:00                    Rosa
Cerrada 10/12/2026 23:00                    Luis
------------------------------------------------
Ventas: 18                           Anuladas: 1
Vendido                                   340.00
Depositos de envases                       13.00
TOTAL VENDIDO                          S/ 353.00
  Efectivo                                218.00
  Yape                                     90.00
  Plin                                      0.00
  Tarjeta                                  45.00
  Fiado                                     0.00
------------------------------------------------
Monto inicial                             100.00
Ventas en efectivo                        250.00
Anulaciones                               -32.00
Ingresos                                   20.00
  Sencillo del banco                       20.00
Retiros                                   -80.00
  Pago de hielo                           -50.00
  Pasaje                                  -30.00
Devolucion de envases                       0.00
ESPERADO                               S/ 258.00
CONTADO                                S/ 256.00
FALTAN                                   S/ 2.00
Nota: di vuelto de mas
------------------------------------------------
Sin boleta hasta S/ 5.00 (0)                0.00
Sin boleta, mas de S/ 5.00 (0)              0.00
================================================'''
          .trim(),
    );
  });

  test('should name the difference: over, or balanced', () {
    expect(
      linesOf(buildClosingSummary(countedAmount: 26000)),
      contains(allOf(startsWith('SOBRAN'), endsWith('S/ 2.00'))),
    );
    expect(
      linesOf(buildClosingSummary(countedAmount: 25800)),
      contains(allOf(startsWith('CUADRA'), endsWith('S/ 0.00'))),
    );
  });

  test('should wrap a long reason under itself, the amount on its first '
      'line', () {
    // Arrange — 200 characters, what the dialog lets her write.
    final reason = ('Pago al proveedor de hielo ' * 8).substring(0, 200).trim();

    // Act
    final lines = linesOf(
      buildClosingSummary(
        withdrawals: [ClosingMovement(reason: reason, amount: -5000)],
        notes: reason,
      ),
    );

    // Assert
    expect(lines.where((line) => line.length > 48), isEmpty);
    final first = lines.indexWhere((l) => l.startsWith('  Pago al proveedor'));
    expect(lines[first], endsWith('-50.00'));
    expect(lines[first + 1], startsWith('  '));
    final printed = lines.map((line) => line.trim()).join(' ');
    expect('hielo'.allMatches(printed).length, greaterThanOrEqualTo(14));
  });

  test('BR-74: should print the external withdrawals between the cash '
      'deposits and the withdrawals, each with its reason', () {
    // Act
    final lines = linesOf(
      buildClosingSummary(
        externalWithdrawals: const [
          ClosingMovement(reason: 'Pedido de una vecina', amount: 1250),
          ClosingMovement(reason: 'Caja para un evento', amount: 4000),
        ],
      ),
    ).map((line) => line.trimRight()).toList();

    // Assert — what the template prints, with only these lines added.
    final from = lines.indexWhere((line) => line.startsWith('Monto inicial'));
    final to = lines.indexWhere((line) => line.startsWith('ESPERADO'));
    expect(lines.sublist(from, to + 1), [
      'Monto inicial                             100.00',
      'Ventas en efectivo                        250.00',
      'Anulaciones                               -32.00',
      'Ingresos                                   20.00',
      '  Sencillo del banco                       20.00',
      'Salidas externas                           52.50',
      '  Pedido de una vecina                     12.50',
      '  Caja para un evento                      40.00',
      'Retiros                                   -80.00',
      '  Pago de hielo                           -50.00',
      '  Pasaje                                  -30.00',
      'Devolucion de envases                       0.00',
      'ESPERADO                               S/ 310.50',
    ]);
    // Every line above ESPERADO that is not the detail of another adds up
    // to it.
    final sum = lines
        .sublist(from, to)
        .where((line) => !line.startsWith('  '))
        .map((line) => int.parse(line.split(' ').last.replaceAll('.', '')))
        .fold(0, (total, amount) => total + amount);
    expect(sum, 31050);
  });

  test('BR-74: should print no line of external withdrawals when there was '
      'none', () {
    expect(
      linesOf(buildClosingSummary()),
      isNot(contains(startsWith('Salidas externas'))),
    );
  });

  test('should wrap the long reason of an external withdrawal within the '
      'paper', () {
    // Arrange — 200 characters, what the dialog lets her write.
    final reason = ('Encargo para la esquina ' * 9).substring(0, 200).trim();

    // Act
    final lines = linesOf(
      buildClosingSummary(
        externalWithdrawals: [ClosingMovement(reason: reason, amount: 1250)],
      ),
    );

    // Assert
    expect(lines.where((line) => line.length > 48), isEmpty);
    final first = lines.indexWhere((l) => l.startsWith('  Encargo para'));
    expect(lines[first], endsWith(' 12.50'));
    final end = lines.indexWhere((l) => l.startsWith('Retiros'));
    final printed = lines
        .sublist(first, end)
        .map((line) => line.replaceFirst(RegExp(r' 12\.50$'), '').trim())
        .join(' ');
    expect(printed, reason);
  });

  test('should print discounts and other movements only when there are '
      'any, so the totals add up', () {
    // Act
    final plain = linesOf(buildClosingSummary());
    final full = linesOf(
      buildClosingSummary(discounts: 500, otherMovements: 1500),
    );

    // Assert
    Matcher line(String label, String amount) =>
        contains(allOf(startsWith(label), endsWith(amount)));
    expect(plain, isNot(contains(startsWith(PrintingStrings.closeDiscounts))));
    expect(plain, isNot(contains(startsWith(PrintingStrings.closeOthers))));
    expect(full, line(PrintingStrings.closeDiscounts, ' -5.00'));
    expect(full, line(PrintingStrings.closeOthers, ' 15.00'));
  });

  test('BR-43: should print the sales with no Boleta, and the consolidated '
      'one or that it was not recorded', () {
    // Arrange
    final undocumented = noUndocumentedSales.copyWith(
      smallCount: 12,
      smallAmount: 3800,
      largeCount: 3,
      largeAmount: 12000,
    );

    // Act
    final pending = linesOf(buildClosingSummary(undocumented: undocumented));
    final recorded = linesOf(
      buildClosingSummary(
        undocumented: undocumented,
        consolidatedBoleta: '001-000051',
      ),
    );

    // Assert
    Matcher line(String start, String end) =>
        contains(allOf(startsWith(start), endsWith(end)));
    expect(pending, line('Sin boleta hasta S/ 5.00 (12)', ' 38.00'));
    expect(pending, line('Sin boleta, mas de S/ 5.00 (3)', ' 120.00'));
    expect(pending, line('  Boleta unica', ' SIN ANOTAR'));
    expect(recorded, line('  Boleta unica', ' 001-000051'));
  });

  test('should mark a reprint, and only a reprint', () {
    expect(
      linesOf(buildClosingSummary(isReprint: true)),
      contains(PrintingStrings.receiptReprint),
    );
    expect(
      linesOf(buildClosingSummary()),
      isNot(contains(PrintingStrings.receiptReprint)),
    );
  });

  test('BR-94: should never open the drawer, and should end with a cut', () {
    // Act
    final bytes = renderer.renderClosingSummary(buildClosingSummary());

    // Assert
    const drawer = [0x1B, 0x70];
    for (var i = 0; i + drawer.length <= bytes.length; i++) {
      expect(bytes.sublist(i, i + drawer.length), isNot(drawer));
    }
    expect(bytes.skip(bytes.length - 3), [0x1D, 0x56, 0x00]);
  });

  test('BR-74: should print the tab payments apart, by method, only when '
      'there were any', () {
    // Act
    final plain = linesOf(buildClosingSummary());
    final full = linesOf(
      buildClosingSummary(
        tabPayments: const [
          ReceiptPayment(method: PaymentMethod.cash, amount: 2000),
          ReceiptPayment(method: PaymentMethod.yape, amount: 1500),
        ],
        cashTabPayments: 2000,
      ),
    );

    // Assert
    int at(List<String> lines, String label, String amount) => lines.indexWhere(
      (line) => line.startsWith(label) && line.trimRight().endsWith(amount),
    );
    expect(at(plain, PrintingStrings.closeTabPayments, ''), -1);
    expect(at(plain, PrintingStrings.closeCashTabPayments, ''), -1);
    final title = at(full, PrintingStrings.closeTabPayments, ' 35.00');
    expect(title, isNot(-1));
    expect(full[title + 1], startsWith('  Efectivo'));
    expect(full[title + 1].trimRight(), endsWith(' 20.00'));
    expect(full[title + 2], startsWith('  Yape'));
    expect(full[title + 2].trimRight(), endsWith(' 15.00'));
    // In the drawer's sum, only its cash.
    expect(at(full, PrintingStrings.closeCashTabPayments, ' 20.00'), isNot(-1));
    expect(at(full, 'ESPERADO', ' 278.00'), isNot(-1));
  });
}
