import 'package:injectable/injectable.dart';
import 'package:intl/intl.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:licoreria_system/features/printing/domain/entities/closing_summary.dart';
import 'package:licoreria_system/features/printing/domain/entities/receipt.dart';

/// A receipt as the bytes an 80 mm ESC/POS printer takes —
/// `docs/hardware/escpos-printer.md`, "Required ESC/POS commands" and
/// "Receipt layout".
///
/// Rendered **once, when the receipt is queued** (ADR-0027): what is stored in
/// `print_queue` is what prints, however many retries it takes. The one
/// exception is the drawer pulse, which only the first attempt carries: see
/// [withoutDrawerPulse].
///
/// **Not yet checked on the store's printer** (open question 1, 2026-12-27):
/// whether it speaks ESC/POS at all, and its code page. Hence the text is ASCII
/// — accents are transliterated, which reads the same on every code page — and
/// nothing here selects one with `ESC t`.
@lazySingleton
class EscPosReceiptRenderer {
  const EscPosReceiptRenderer();

  /// Font A on an 80 mm roll: 576 dots ÷ 12.
  static const int _columns = 48;

  /// The quantity column, and the indent of every line under it. A quantity
  /// of 1,000 or more takes the room it needs from the description.
  static const int _quantityWidth = 3;
  static const int _indent = _quantityWidth + 2;

  /// Room for `S/ 9,999.99` and then some.
  static const int _amountWidth = 12;

  static final DateFormat _dateTime = DateFormat('dd/MM/yyyy HH:mm');
  static final DateFormat _date = DateFormat('dd/MM/yyyy');

  // ESC/POS commands.
  static const List<int> _init = [0x1B, 0x40];
  static const List<int> _alignLeft = [0x1B, 0x61, 0x00];
  static const List<int> _alignCenter = [0x1B, 0x61, 0x01];
  static const List<int> _boldOn = [0x1B, 0x45, 0x01];
  static const List<int> _boldOff = [0x1B, 0x45, 0x00];
  static const List<int> _cut = [0x1D, 0x56, 0x00];

  /// Pin 2, 50 ms on, 500 ms off.
  static const List<int> _openDrawer = [0x1B, 0x70, 0x00, 0x19, 0xFA];
  static const int _lineFeed = 0x0A;

  /// Lines fed before the cut, so the last one clears the cutter.
  static const int _feedBeforeCut = 4;

  List<int> render(Receipt receipt) {
    final out = _Output()..add(_init);
    // The drawer first: she counts the change while the ticket prints.
    if (receipt.opensCashDrawer) out.add(_openDrawer);

    final store = receipt.store;
    out.add(_alignCenter);
    if (store != null) {
      out
        ..line(_rule('='))
        ..add(_boldOn)
        ..line(store.tradeName)
        ..add(_boldOff)
        ..line(
          [
            '${PrintingStrings.receiptRuc}${store.ruc}',
            if (store.phone case final phone? when phone.isNotEmpty)
              '${PrintingStrings.receiptPhone}$phone',
          ].join('  '),
        )
        ..line(store.address);
    }
    out.line(_rule('='));
    if (receipt.isReprint) out.line(PrintingStrings.receiptReprint);
    out
      ..add(_alignLeft)
      ..add(_boldOn)
      ..line(
        '${PrintingStrings.receiptNumber}'
        '${receipt.receiptNumber.toString().padLeft(6, '0')}',
      )
      ..add(_boldOff);
    if (receipt.boleta case final boleta?) {
      out.line('${PrintingStrings.receiptBoleta}$boleta');
    }
    if (receipt.customerName case final name?) {
      out.line('${PrintingStrings.receiptCustomer}$name');
    }
    final soldAt = DateTime.fromMillisecondsSinceEpoch(receipt.occurredAt);
    out.line(switch (receipt.businessDay) {
      null => _dateTime.format(soldAt),
      final day => _pair(
        _dateTime.format(soldAt),
        '${PrintingStrings.receiptBusinessDay}${_date.format(day)}',
      ),
    });

    out
      ..line(_rule('-'))
      ..line(
        _pair(
          '${PrintingStrings.receiptQuantity} '
          '${PrintingStrings.receiptDescription}',
          PrintingStrings.receiptAmount,
        ),
      )
      ..line(_rule('-'));
    for (final line in receipt.lines) {
      _item(out, line);
    }
    if (receipt.deposits.isNotEmpty) {
      out.line(PrintingStrings.receiptDeposits);
      for (final deposit in receipt.deposits) {
        _item(out, deposit);
      }
    }

    out
      ..line(_rule('-'))
      ..line(
        _total(PrintingStrings.receiptSubtotal, _amount(receipt.subtotal)),
      );
    if (receipt.discount != 0) {
      out.line(
        _total(
          PrintingStrings.receiptDiscount,
          '-${_amount(receipt.discount)}',
        ),
      );
    }
    out
      ..add(_boldOn)
      ..line(_total(PrintingStrings.receiptTotal, _money(receipt.total)))
      ..add(_boldOff)
      ..line(_rule('-'));
    for (final payment in receipt.payments) {
      // A payment is what it adds to the sale (INV-10), change left out. The
      // customer handed over more: what they gave is the two together.
      final given = payment.method == PaymentMethod.cash
          ? payment.amount + (receipt.change ?? 0)
          : payment.amount;
      out.line(_pair(_methodLabel(payment.method), _money(given)));
    }
    if (receipt.change case final change? when change > 0) {
      out.line(_pair(PrintingStrings.receiptChange, _money(change)));
    }

    out
      ..line(_rule('='))
      ..add(_alignCenter)
      ..add(_boldOn)
      ..line(PrintingStrings.receiptNotice)
      ..add(_boldOff);
    // A customer who already has their Boleta is not offered one (BR-40).
    if (receipt.boleta == null) out.line(PrintingStrings.receiptNoticeHelp);
    out.line(_rule('='));
    if (store?.footer case final footer? when footer.trim().isNotEmpty) {
      for (final text in footer.split('\n')) {
        out.line(text);
      }
    }
    return (out
          ..add(_alignLeft)
          ..feed(_feedBeforeCut)
          ..add(_cut))
        .bytes;
  }

  /// The closing summary — BR-74, F6 step 6. No store header and no "not a
  /// tax document" notice: it stays in the store. It never opens the drawer,
  /// which she has just counted.
  List<int> renderClosingSummary(ClosingSummary summary) {
    String at(int millis) =>
        _dateTime.format(DateTime.fromMillisecondsSinceEpoch(millis));

    final out = _Output()
      ..add(_init)
      ..add(_alignCenter)
      ..line(_rule('='))
      ..add(_boldOn)
      ..line(PrintingStrings.closeTitle)
      ..add(_boldOff)
      ..line(_rule('='));
    if (summary.isReprint) out.line(PrintingStrings.receiptReprint);
    out
      ..add(_alignLeft)
      ..line(
        '${PrintingStrings.receiptBusinessDay}'
        '${_date.format(summary.businessDay)}',
      )
      ..line(
        _pair(
          '${PrintingStrings.closeOpened}${at(summary.openedAt)}',
          summary.openedBy,
        ),
      )
      ..line(
        _pair(
          '${PrintingStrings.closeClosed}${at(summary.closedAt)}',
          summary.closedBy,
        ),
      )
      ..line(_rule('-'))
      ..line(
        _pair(
          '${PrintingStrings.closeSales}${summary.completedSales}',
          '${PrintingStrings.closeVoidedSales}${summary.voidedSales}',
        ),
      )
      ..line(_pair(PrintingStrings.closeSold, _amount(summary.merchandise)))
      ..line(_pair(PrintingStrings.closeDeposits, _amount(summary.deposits)));
    if (summary.discounts != 0) {
      out.line(
        _pair(PrintingStrings.closeDiscounts, _amount(-summary.discounts)),
      );
    }
    out
      ..add(_boldOn)
      ..line(_pair(PrintingStrings.closeTotalSold, _money(summary.totalSold)))
      ..add(_boldOff);
    for (final payment in summary.payments) {
      _detail(out, _methodLabel(payment.method), payment.amount);
    }
    // Money for what was sold before: apart, so neither total carries the
    // other (decided 2026-12-12).
    if (summary.tabPayments.isNotEmpty) {
      out
        ..line(_rule('-'))
        ..add(_boldOn)
        ..line(
          _pair(PrintingStrings.closeTabPayments, _money(summary.totalTabPaid)),
        )
        ..add(_boldOff);
      for (final payment in summary.tabPayments) {
        _detail(out, _methodLabel(payment.method), payment.amount);
      }
    }

    void group(String label, List<ClosingMovement> movements) {
      out.line(
        _pair(label, _amount(movements.fold(0, (sum, m) => sum + m.amount))),
      );
      for (final movement in movements) {
        _detail(out, movement.reason, movement.amount);
      }
    }

    out
      ..line(_rule('-'))
      ..line(
        _pair(PrintingStrings.closeOpeningFloat, _amount(summary.openingFloat)),
      )
      ..line(_pair(PrintingStrings.closeCashSales, _amount(summary.cashSales)));
    if (summary.cashTabPayments != 0) {
      out.line(
        _pair(
          PrintingStrings.closeCashTabPayments,
          _amount(summary.cashTabPayments),
        ),
      );
    }
    out.line(_pair(PrintingStrings.closeVoids, _amount(summary.voids)));
    group(PrintingStrings.closeCashDeposits, summary.cashDeposits);
    if (summary.externalWithdrawals.isNotEmpty) {
      group(
        PrintingStrings.closeExternalWithdrawals,
        summary.externalWithdrawals,
      );
    }
    group(PrintingStrings.closeWithdrawals, summary.withdrawals);
    out.line(
      _pair(PrintingStrings.closeRefunds, _amount(summary.returnableRefunds)),
    );
    if (summary.otherMovements != 0) {
      out.line(
        _pair(PrintingStrings.closeOthers, _amount(summary.otherMovements)),
      );
    }
    final difference = switch (summary.variance) {
      0 => PrintingStrings.closeBalanced,
      < 0 => PrintingStrings.closeShort,
      _ => PrintingStrings.closeOver,
    };
    out
      ..add(_boldOn)
      ..line(
        _pair(PrintingStrings.closeExpected, _money(summary.expectedAmount)),
      )
      ..line(_pair(PrintingStrings.closeCounted, _money(summary.countedAmount)))
      ..line(_pair(difference, _money(summary.variance.abs())))
      ..add(_boldOff);
    if (summary.notes case final notes?) {
      out.line('${PrintingStrings.closeNotes}$notes');
    }
    final undocumented = summary.undocumented;
    final threshold = _amount(undocumented.threshold);
    out
      ..line(_rule('-'))
      ..line(
        _pair(
          AppStrings.replace(PrintingStrings.closeUndocumentedSmall, {
            'amount': threshold,
            'count': '${undocumented.smallCount}',
          }),
          _amount(undocumented.smallAmount),
        ),
      );
    if (undocumented.callsForConsolidated) {
      out.line(
        _pair(
          PrintingStrings.closeConsolidated,
          summary.consolidatedBoleta ?? PrintingStrings.closeNotIssued,
        ),
      );
    }
    out.line(
      _pair(
        AppStrings.replace(PrintingStrings.closeUndocumentedLarge, {
          'amount': threshold,
          'count': '${undocumented.largeCount}',
        }),
        _amount(undocumented.largeAmount),
      ),
    );
    return (out
          ..line(_rule('='))
          ..feed(_feedBeforeCut)
          ..add(_cut))
        .bytes;
  }

  /// [bytes] as [render] made them, the drawer pulse taken out.
  ///
  /// The drawer opens at checkout or not at all (BR-94, decided 2026-12-11):
  /// a ticket printed later, after paper was loaded or the app was reopened,
  /// must not open it with nobody paying.
  static List<int> withoutDrawerPulse(List<int> bytes) {
    const start = [..._init, ..._openDrawer];
    if (bytes.length < start.length) return bytes;
    for (var i = 0; i < start.length; i++) {
      if (bytes[i] != start[i]) return bytes;
    }
    return [..._init, ...bytes.skip(start.length)];
  }

  /// A page to check the printer from the Impresora screen: the width ruler
  /// shows whether 48 columns fit on one line.
  List<int> renderTestPage({required DateTime at}) {
    final ruler = StringBuffer();
    for (var i = 1; i <= _columns; i++) {
      ruler.write(i % 10);
    }
    return (_Output()
          ..add(_init)
          ..add(_alignCenter)
          ..line(_rule('='))
          ..add(_boldOn)
          ..line(PrintingStrings.testTitle)
          ..add(_boldOff)
          ..line(PrintingStrings.testBody)
          ..line(_dateTime.format(at))
          ..line(_rule('='))
          ..add(_alignLeft)
          ..line(ruler.toString())
          ..line(
            AppStrings.replace(PrintingStrings.testColumns, {
              'columns': '$_columns',
            }),
          )
          ..feed(_feedBeforeCut)
          ..add(_cut))
        .bytes;
  }

  /// One merchandise or deposit line, the description wrapped under itself
  /// when it does not fit, and the chilled surcharge indented beneath.
  void _item(_Output out, ReceiptLine line) {
    final amount = _amount(line.amount);
    final quantity = '${line.quantity}'.padLeft(_quantityWidth);
    final room = _columns - quantity.length - 2 - amount.length - 1;
    final words = _wrap(_ascii(line.description), room);
    out.line('$quantity  ${words.first.padRight(room)} $amount');
    for (final rest in words.skip(1)) {
      out.line('${' ' * _indent}$rest');
    }
    if (line.chilledSurcharge > 0) {
      out.line(
        '${' ' * _indent}'
        '${_pair(PrintingStrings.receiptChilled, _amount(line.chilledSurcharge), width: _columns - _indent)}',
      );
    }
  }

  /// A line of the closing summary under its total: indented, the text
  /// wrapped under itself and the amount at the right edge of the first line.
  void _detail(_Output out, String text, int centimos) {
    const indent = '  ';
    final amount = _amount(centimos);
    final room = _columns - indent.length - amount.length - 1;
    final lines = _wrap(_ascii(text), room);
    out.line('$indent${lines.first.padRight(room)} $amount');
    for (final rest in lines.skip(1)) {
      out.line('$indent$rest');
    }
  }

  static String _methodLabel(PaymentMethod method) => switch (method) {
    PaymentMethod.cash => PrintingStrings.receiptCash,
    PaymentMethod.yape => PrintingStrings.receiptYape,
    PaymentMethod.plin => PrintingStrings.receiptPlin,
    PaymentMethod.card => PrintingStrings.receiptCard,
    PaymentMethod.tab => PrintingStrings.receiptTab,
  };

  static String _rule(String char) => char * _columns;

  /// [left] and [right] at either end of a line of [width].
  static String _pair(String left, String right, {int width = _columns}) {
    final gap = width - left.length - right.length;
    return gap < 1 ? '$left $right' : '$left${' ' * gap}$right';
  }

  /// A total, label and amount pushed to the right edge.
  static String _total(String label, String amount) =>
      '$label ${amount.padLeft(_amountWidth)}'.padLeft(_columns);

  /// `8700` becomes `87.00`: no symbol and no grouping.
  static String _amount(int centimos) => Money.formatForInput(centimos);

  static String _money(int centimos) =>
      '${PrintingStrings.receiptCurrency} ${_amount(centimos)}';

  /// [text] in lines of at most [width], broken between words where it can.
  static List<String> _wrap(String text, int width) {
    final lines = <String>[];
    var current = '';
    for (final word in text.split(RegExp(r'\s+'))) {
      if (word.isEmpty) continue;
      var rest = word;
      while (rest.length > width) {
        if (current.isNotEmpty) {
          lines.add(current);
          current = '';
        }
        lines.add(rest.substring(0, width));
        rest = rest.substring(width);
      }
      if (current.isEmpty) {
        current = rest;
      } else if (current.length + 1 + rest.length <= width) {
        current = '$current $rest';
      } else {
        lines.add(current);
        current = rest;
      }
    }
    lines.add(current);
    return lines;
  }

  static const Map<String, String> _transliterations = {
    'á': 'a',
    'é': 'e',
    'í': 'i',
    'ó': 'o',
    'ú': 'u',
    'ü': 'u',
    'ñ': 'n',
    'Á': 'A',
    'É': 'E',
    'Í': 'I',
    'Ó': 'O',
    'Ú': 'U',
    'Ü': 'U',
    'Ñ': 'N',
    // Imported brands: Jägermeister, Moët, Curaçao.
    'À': 'A',
    'Â': 'A',
    'Ã': 'A',
    'Ä': 'A',
    'Å': 'A',
    'Æ': 'AE',
    'Ç': 'C',
    'È': 'E',
    'Ê': 'E',
    'Ë': 'E',
    'Ì': 'I',
    'Î': 'I',
    'Ï': 'I',
    'Ò': 'O',
    'Ô': 'O',
    'Õ': 'O',
    'Ö': 'O',
    'Ø': 'O',
    'Ù': 'U',
    'Û': 'U',
    'ß': 'ss',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'å': 'a',
    'æ': 'ae',
    'ç': 'c',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'ì': 'i',
    'î': 'i',
    'ï': 'i',
    'ò': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ø': 'o',
    'ù': 'u',
    'û': 'u',
    'Œ': 'OE',
    'œ': 'oe',
    '°': 'o',
    'º': 'o',
    'ª': 'a',
    '¿': '',
    '¡': '',
    '–': '-',
    '—': '-',
    '‘': "'",
    '’': "'",
    '“': '"',
    '”': '"',
    '…': '...',
    '·': '-',
  };

  /// [text] as printable ASCII: accents dropped, anything else unknown
  /// printed as `?` rather than as a code page's guess.
  static String _ascii(String text) {
    final out = StringBuffer();
    for (final rune in text.runes) {
      final char = String.fromCharCode(rune);
      if (rune >= 0x20 && rune <= 0x7E) {
        out.write(char);
      } else {
        out.write(_transliterations[char] ?? (rune == 0x09 ? ' ' : '?'));
      }
    }
    return out.toString();
  }
}

/// The bytes being built, every line ASCII and ended by a line feed.
class _Output {
  final List<int> bytes = [];

  void add(List<int> command) => bytes.addAll(command);

  /// [text] as one line, or as several when it is wider than the roll: an
  /// address cut at the edge would lose the part that finds the store.
  void line(String text) {
    final ascii = EscPosReceiptRenderer._ascii(text);
    final lines = ascii.length > EscPosReceiptRenderer._columns
        ? EscPosReceiptRenderer._wrap(ascii, EscPosReceiptRenderer._columns)
        : [ascii];
    for (final fitted in lines) {
      bytes
        ..addAll(fitted.codeUnits)
        ..add(EscPosReceiptRenderer._lineFeed);
    }
  }

  void feed(int lines) => bytes.addAll([0x1B, 0x64, lines]);
}
