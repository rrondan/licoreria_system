import 'package:injectable/injectable.dart';
import 'package:intl/intl.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:licoreria_system/features/printing/domain/entities/receipt.dart';

/// A receipt as the bytes an 80 mm ESC/POS printer takes —
/// `docs/hardware/escpos-printer.md`, "Required ESC/POS commands" and
/// "Receipt layout".
///
/// Rendered **once, when the receipt is queued** (ADR-0027): what is stored in
/// `print_queue` is what prints, however many retries it takes.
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

  /// The quantity column, and the indent of every line under it.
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
      out.line(_pair(_methodLabel(payment.method), _money(payment.amount)));
    }
    if (receipt.change case final change? when change > 0) {
      out.line(_pair(PrintingStrings.receiptChange, _money(change)));
    }

    out
      ..line(_rule('='))
      ..add(_alignCenter)
      ..add(_boldOn)
      ..line(PrintingStrings.receiptNotice)
      ..add(_boldOff)
      ..line(PrintingStrings.receiptNoticeHelp)
      ..line(_rule('='));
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
    final room = _columns - _indent - amount.length - 1;
    final words = _wrap(_ascii(line.description), room);
    final quantity = '${line.quantity}'.padLeft(_quantityWidth);
    out.line(
      '$quantity  ${words.first.padRight(room)} $amount'.padLeft(_columns),
    );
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

  static String _methodLabel(String method) => switch (method) {
    'cash' => PrintingStrings.receiptCash,
    'yape' => PrintingStrings.receiptYape,
    'plin' => PrintingStrings.receiptPlin,
    'card' => PrintingStrings.receiptCard,
    'tab' => PrintingStrings.receiptTab,
    _ => method,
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

  /// `8700` becomes `87.00`: integer arithmetic, no grouping.
  static String _amount(int centimos) {
    final sign = centimos < 0 ? '-' : '';
    final value = centimos.abs();
    return '$sign${value ~/ 100}.${(value % 100).toString().padLeft(2, '0')}';
  }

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
