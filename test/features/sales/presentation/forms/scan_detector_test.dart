import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/sales/presentation/forms/scan_detector.dart';

void main() {
  late DateTime now;
  late ScanDetector detector;
  late String typed;

  setUp(() {
    now = DateTime(2026, 12, 10, 10);
    detector = ScanDetector(now: () => now);
    typed = '';
  });

  /// Types [text] one character at a time, [gap] apart.
  void type(String text, Duration gap) {
    for (final char in text.split('')) {
      now = now.add(gap);
      typed += char;
      detector.textChanged(typed);
    }
  }

  const scanner = Duration(milliseconds: 10);
  const person = Duration(milliseconds: 250);

  test('BR-92: a fast burst is a scan of quantity 1', () {
    type('7750182000123', scanner);
    expect(detector.read('7750182000123'), (
      quantity: 1,
      term: '7750182000123',
    ));
  });

  test('F1 step 5: a number typed before the scan is the quantity', () {
    type('6', person);
    now = now.add(const Duration(seconds: 2));
    type('7750182000123', scanner);
    expect(detector.read('67750182000123'), (
      quantity: 6,
      term: '7750182000123',
    ));
  });

  test('a code typed by hand is one code, not a quantity and a code', () {
    type('7750182000123', person);
    expect(detector.read('7750182000123'), (
      quantity: 1,
      term: '7750182000123',
    ));
  });

  test('6* in front gives the quantity without a scanner', () {
    type('6*7750182000123', person);
    expect(detector.read('6*7750182000123'), (
      quantity: 6,
      term: '7750182000123',
    ));
  });

  test('6* in front of a name gives its quantity too', () {
    expect(detector.read('12*pilsen'), (quantity: 12, term: 'pilsen'));
  });

  test('a short fast run is a quick typist, not a scan', () {
    type('2', person);
    type('ron', scanner);
    expect(detector.read('2ron'), (quantity: 1, term: '2ron'));
  });

  test('after a deletion nothing earlier counts as a burst', () {
    type('6', person);
    type('7750182000123', scanner);
    detector.textChanged('6775018200012');
    expect(detector.read('6775018200012'), (
      quantity: 1,
      term: '6775018200012',
    ));
  });
}
