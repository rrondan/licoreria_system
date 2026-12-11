/// Tells a scan from typing, and reads a quantity typed before it — BR-92 and
/// F1 step 5.
///
/// The scanner types its code in a burst, characters less than ~50 ms apart,
/// and ends with Enter. A person types slower. So the field records when each
/// character arrived, and on Enter the fast run at the end is the scanned
/// code; digits typed slowly before it are the quantity: "6", then a scan,
/// sells 6.
///
/// **`6*` before a code or a name does the same, explicitly.** Chosen by the
/// developer on 2026-12-10, so a quantity can be given without a scanner
/// attached — the screen is walked by hand before one is — and when the
/// timing cannot tell (a code typed by hand after the quantity).
class ScanDetector {
  ScanDetector({DateTime Function()? now}) : _now = now ?? DateTime.now;

  /// BR-92's "~50 ms".
  static const Duration _maxGap = Duration(milliseconds: 50);

  /// Fewer fast characters than this are a quick typist, not a scan.
  static const int _minScanLength = 6;

  /// The explicit quantity separator: `6*7750182000123`.
  static const String _quantitySeparator = '*';

  final DateTime Function() _now;
  final List<DateTime> _arrivals = [];
  String _text = '';

  /// Called with the field's text on every change.
  void textChanged(String text) {
    final at = _now();
    if (text.length > _text.length && text.startsWith(_text)) {
      for (var i = _text.length; i < text.length; i++) {
        _arrivals.add(at);
      }
    } else {
      // An edit in the middle, a deletion, a clear: nothing typed before it
      // can be part of a burst any more.
      final slow = at.subtract(_maxGap * 2);
      _arrivals
        ..clear()
        ..addAll(List.filled(text.length, slow));
    }
    _text = text;
  }

  /// Splits [text] — what the field holds on Enter — into a quantity and the
  /// rest, a barcode or a name. The quantity is 1 unless one was typed.
  ({int quantity, String term}) read(String text) {
    final explicit = _explicitQuantity(text);
    if (explicit != null) return explicit;

    final burstStart = _burstStart(text);
    if (burstStart != null && burstStart > 0) {
      final prefix = text.substring(0, burstStart).trim();
      final quantity = int.tryParse(prefix);
      if (quantity != null && quantity > 0) {
        return (quantity: quantity, term: text.substring(burstStart).trim());
      }
    }
    return (quantity: 1, term: text.trim());
  }

  /// Clears the record, once the field is emptied after a submit.
  void reset() {
    _arrivals.clear();
    _text = '';
  }

  ({int quantity, String term})? _explicitQuantity(String text) {
    final at = text.indexOf(_quantitySeparator);
    if (at <= 0) return null;
    final quantity = int.tryParse(text.substring(0, at).trim());
    if (quantity == null || quantity < 1) return null;
    return (quantity: quantity, term: text.substring(at + 1).trim());
  }

  /// Where the fast run at the end of [text] starts, if it is long enough to
  /// be a scan.
  int? _burstStart(String text) {
    if (text != _text || _arrivals.length != text.length) return null;
    var start = text.length - 1;
    while (start > 0 &&
        _arrivals[start].difference(_arrivals[start - 1]) < _maxGap) {
      start--;
    }
    return text.length - start >= _minScanLength ? start : null;
  }
}
