import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:licoreria_system/features/printing/data/renderers/esc_pos_receipt_renderer.dart';
import 'package:licoreria_system/features/printing/domain/entities/receipt.dart';

import '../../../../support/fake_clock.dart';
import '../../../../support/printing_fixtures.dart';

/// The receipt as bytes — `docs/hardware/escpos-printer.md`, "Receipt
/// layout".
void main() {
  const renderer = EscPosReceiptRenderer();
  const init = [0x1B, 0x40];
  const drawer = [0x1B, 0x70, 0x00, 0x19, 0xFA];
  const cut = [0x1D, 0x56, 0x00];

  List<String> linesOf(Receipt receipt) =>
      printedLines(renderer.render(receipt));

  int indexOf(List<String> lines, String text) =>
      lines.indexWhere((line) => line.contains(text));

  test('should start by initializing the printer and end with a cut', () {
    // Act
    final bytes = renderer.render(buildReceipt(opensCashDrawer: false));

    // Assert
    expect(bytes.take(2), init);
    expect(bytes.skip(bytes.length - 3), cut);
  });

  test('BR-94: a cash sale opens the drawer before anything prints', () {
    // Act
    final bytes = renderer.render(buildReceipt());

    // Assert
    expect(bytes.sublist(2, 7), drawer);
  });

  test('BR-94: a sale with no cash leaves the drawer shut', () {
    // Act
    final bytes = renderer.render(buildReceipt(opensCashDrawer: false));

    // Assert
    for (var i = 0; i + drawer.length <= bytes.length; i++) {
      expect(bytes.sublist(i, i + drawer.length), isNot(drawer));
    }
  });

  group('withoutDrawerPulse — BR-94, the first attempt only', () {
    test('should take the pulse out and leave the rest as it was', () {
      // Act
      final late = EscPosReceiptRenderer.withoutDrawerPulse(
        renderer.render(buildReceipt()),
      );

      // Assert
      expect(late, renderer.render(buildReceipt(opensCashDrawer: false)));
    });

    test('should leave bytes with no pulse alone', () {
      final bytes = renderer.render(buildReceipt(opensCashDrawer: false));
      expect(EscPosReceiptRenderer.withoutDrawerPulse(bytes), bytes);
      expect(EscPosReceiptRenderer.withoutDrawerPulse(const [0x41]), [0x41]);
    });
  });

  test('should fit every line in 48 columns', () {
    // Act
    final lines = linesOf(
      buildReceipt(
        store: testStore.copyWith(
          address:
              'Avenida de los Ejemplos Muy Largos 1234, Urbanizacion Ficticia, '
              'Distrito Inventado, Lima',
        ),
        lines: const [
          ReceiptLine(
            quantity: 120,
            description:
                'Whisky Escoces de Malta Unica Doce Anos Edicion Especial '
                'Caja de Regalo',
            amount: 1234567,
            chilledSurcharge: 0,
          ),
        ],
      ),
    );

    // Assert
    for (final line in lines) {
      expect(line.length, lessThanOrEqualTo(48), reason: line);
    }
  });

  test('a quantity of 1,000 or more should keep its line at 48 columns, the '
      'amount at the right edge', () {
    // Act
    final lines = linesOf(
      buildReceipt(
        lines: const [
          ReceiptLine(
            quantity: 12000,
            description:
                'Whisky Escoces de Malta Unica Doce Anos Edicion Especial',
            amount: 25000,
            chilledSurcharge: 0,
          ),
        ],
      ),
    );

    // Assert
    final first = lines[indexOf(lines, 'Whisky')];
    expect(first, startsWith('12000  Whisky'));
    expect(first, endsWith(' 250.00'));
    expect(first.length, 48);
  });

  test('should wrap a long description under itself, the amount at the '
      'right edge of its first line', () {
    // Act
    final lines = linesOf(
      buildReceipt(
        lines: const [
          ReceiptLine(
            quantity: 1,
            description:
                'Whisky Escoces de Malta Unica Doce Anos Edicion Especial',
            amount: 25000,
            chilledSurcharge: 0,
          ),
        ],
      ),
    );

    // Assert
    final first = indexOf(lines, 'Whisky');
    expect(lines[first], endsWith('250.00'));
    expect(lines[first].length, 48);
    expect(lines[first + 1], startsWith('     '));
    expect(lines[first + 1].trim(), isNotEmpty);
  });

  test('BR-40: should print the "not a tax document" notice', () {
    // Act
    final lines = linesOf(buildReceipt());

    // Assert
    expect(indexOf(lines, PrintingStrings.receiptNotice), isNot(-1));
    expect(indexOf(lines, PrintingStrings.receiptNoticeHelp), isNot(-1));
  });

  test('should print the store, the receipt number in six digits and the '
      'footer', () {
    // Act
    final lines = linesOf(buildReceipt());

    // Assert
    expect(indexOf(lines, 'Licoreria Demo'), isNot(-1));
    expect(indexOf(lines, 'RUC: 00000000000  Tel: 999 999 999'), isNot(-1));
    expect(indexOf(lines, 'TICKET INTERNO Nro. 000123'), isNot(-1));
    expect(indexOf(lines, 'Gracias por su compra'), isNot(-1));
  });

  test('should print without a header before the store is set up', () {
    // Act
    final lines = linesOf(buildReceipt(store: null));

    // Assert
    expect(indexOf(lines, 'RUC'), -1);
    expect(indexOf(lines, 'TICKET INTERNO'), isNot(-1));
  });

  test('BR-18: should print the chilled surcharge indented under its line', () {
    // Act
    final lines = linesOf(buildReceipt());

    // Assert
    final product = indexOf(lines, 'Cerveza Pilsen 650ml Botella');
    expect(lines[product], startsWith('  2  '));
    expect(lines[product], endsWith('9.00'));
    expect(lines[product + 1], startsWith('     HELADA'));
    expect(lines[product + 1], endsWith('1.00'));
  });

  test('should print the deposits in a block of their own after the '
      'merchandise (decided 2026-12-11)', () {
    // Act
    final lines = linesOf(buildReceipt());

    // Assert
    final product = indexOf(lines, 'Cerveza Pilsen');
    final heading = lines.indexOf(PrintingStrings.receiptDeposits);
    final deposit = indexOf(lines, 'Botella 650ml retornable');
    expect(heading, greaterThan(product));
    expect(deposit, heading + 1);
    expect(lines[deposit], endsWith('1.00'));
  });

  test('should leave the deposits block out when nothing was charged', () {
    // Act
    final lines = linesOf(buildReceipt(deposits: const []));

    // Assert
    expect(lines, isNot(contains(PrintingStrings.receiptDeposits)));
  });

  test('should print the total, the cash the customer gave and the change', () {
    // Act: S/ 11.00 paid with S/ 24.00.
    final lines = linesOf(buildReceipt());

    // Assert
    expect(lines[indexOf(lines, 'SUBTOTAL')], endsWith('11.00'));
    expect(lines[indexOf(lines, ' TOTAL')], endsWith('S/ 11.00'));
    expect(lines[indexOf(lines, 'Efectivo')], endsWith('S/ 24.00'));
    expect(lines[indexOf(lines, 'Vuelto')], endsWith('S/ 13.00'));
  });

  test('a reprint prints the cash the sale kept: the change was never '
      'stored', () {
    final lines = linesOf(buildReceipt(isReprint: true, change: null));
    expect(lines[indexOf(lines, 'Efectivo')], endsWith('S/ 11.00'));
  });

  test('a mixed payment prints what each method paid', () {
    // Act
    final lines = linesOf(
      buildReceipt(
        change: 0,
        payments: const [
          ReceiptPayment(method: PaymentMethod.cash, amount: 600),
          ReceiptPayment(method: PaymentMethod.yape, amount: 500),
        ],
      ),
    );

    // Assert
    expect(lines[indexOf(lines, 'Efectivo')], endsWith('S/ 6.00'));
    expect(lines[indexOf(lines, 'Yape')], endsWith('S/ 5.00'));
  });

  test('should print a discount only when there is one', () {
    expect(indexOf(linesOf(buildReceipt()), 'DESCUENTO'), -1);
    final lines = linesOf(buildReceipt(discount: 100));
    expect(lines[indexOf(lines, 'DESCUENTO')], endsWith('-1.00'));
  });

  test('should name each method as she does', () {
    // Act
    final lines = linesOf(
      buildReceipt(
        payments: const [
          ReceiptPayment(method: PaymentMethod.cash, amount: 100),
          ReceiptPayment(method: PaymentMethod.yape, amount: 400),
          ReceiptPayment(method: PaymentMethod.plin, amount: 200),
          ReceiptPayment(method: PaymentMethod.card, amount: 300),
          ReceiptPayment(method: PaymentMethod.tab, amount: 100),
        ],
      ),
    );

    // Assert
    for (final label in ['Efectivo', 'Yape', 'Plin', 'Tarjeta', 'Fiado']) {
      expect(indexOf(lines, label), isNot(-1), reason: label);
    }
  });

  test('BR-22: a reprint says so, and prints no change — it was never '
      'stored', () {
    // Act
    final lines = linesOf(buildReceipt(isReprint: true, change: null));

    // Assert
    expect(indexOf(lines, PrintingStrings.receiptReprint), isNot(-1));
    expect(indexOf(lines, 'Vuelto'), -1);
  });

  test('should print no change when the amount was exact', () {
    expect(indexOf(linesOf(buildReceipt(change: 0)), 'Vuelto'), -1);
  });

  test('ADR-0030: should print the business day only when it is not the '
      'calendar date', () {
    expect(indexOf(linesOf(buildReceipt()), 'Dia operativo'), -1);
    expect(linesOf(buildReceipt()), contains('10/12/2026 10:00'));

    final lines = linesOf(buildReceipt(businessDay: DateTime(2026, 12, 9)));
    expect(lines[indexOf(lines, 'Dia operativo')], endsWith('09/12/2026'));
  });

  test('BR-41: should print the Boleta filled in from the book', () {
    final lines = linesOf(buildReceipt(boleta: 'B001-000045'));
    expect(indexOf(lines, 'Boleta: B001-000045'), isNot(-1));
  });

  test('F9: a sale on the tab should print whose it is, and what went on '
      'it', () {
    final lines = linesOf(
      buildReceipt(
        customerName: 'Cliente Uno',
        payments: const [
          ReceiptPayment(method: PaymentMethod.cash, amount: 600),
          ReceiptPayment(method: PaymentMethod.tab, amount: 500),
        ],
        change: null,
      ),
    );
    expect(indexOf(lines, 'Cliente: Cliente Uno'), isNot(-1));
    final tab = lines.singleWhere((line) => line.contains('Fiado'));
    expect(tab.trimRight(), endsWith(' 5.00'));
    expect(indexOf(linesOf(buildReceipt()), 'Cliente:'), -1);
  });

  test('BR-40: should not offer a Boleta the sale already has, and still say '
      'the receipt is not one', () {
    final lines = linesOf(buildReceipt(boleta: 'B001-000045'));
    expect(indexOf(lines, PrintingStrings.receiptNoticeHelp), -1);
    expect(indexOf(lines, PrintingStrings.receiptNotice), isNot(-1));
  });

  test('should print accents as plain letters, the same on any code page', () {
    // Act
    final bytes = renderer.render(
      buildReceipt(
        lines: const [
          ReceiptLine(
            quantity: 1,
            description: 'Pisco Quebranta Ñaña Añejo',
            amount: 4500,
            chilledSurcharge: 0,
          ),
        ],
      ),
    );

    // Assert
    expect(
      printedLines(bytes),
      contains(contains('Pisco Quebranta Nana Anejo')),
    );
    // Every printed character is ASCII.
    expect(bytes.where((b) => b > 0x7F && b != 0xFA), isEmpty);
  });

  test('should print the accents of imported brands as plain letters', () {
    // Act
    final lines = linesOf(
      buildReceipt(
        lines: const [
          ReceiptLine(
            quantity: 1,
            description: 'Jägermeister Moët Curaçao Höegaarden',
            amount: 4500,
            chilledSurcharge: 0,
          ),
        ],
      ),
    );

    // Assert
    expect(lines, contains(contains('Jagermeister Moet Curacao Hoegaarden')));
  });

  test('the test page should show the 48 columns on one line', () {
    // Act
    final lines = printedLines(renderer.renderTestPage(at: tenAm));

    // Assert
    expect(lines, contains('${'1234567890' * 4}12345678'));
    expect(indexOf(lines, PrintingStrings.testTitle), isNot(-1));
    expect(indexOf(lines, '10/12/2026 10:00'), isNot(-1));
  });
}
