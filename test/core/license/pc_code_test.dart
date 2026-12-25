import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/license/pc_code.dart';

void main() {
  const guid = '00000000-0000-0000-0000-000000000000';

  test('BR-128: the code should come from the identifier of Windows', () {
    expect(PcCode.fromMachineGuid(guid), '7LP5-Z27Z-MDNL-NVEP');
  });

  test('BR-128: capitals and spaces around it should not change the code', () {
    const letters = 'abcdef00-0000-0000-0000-0000000000ff';

    expect(
      PcCode.fromMachineGuid('  ${letters.toUpperCase()}\n'),
      PcCode.fromMachineGuid(letters),
    );
    expect(
      PcCode.fromMachineGuid(letters),
      isNot(PcCode.fromMachineGuid(guid)),
    );
  });

  test('BR-128: only four groups of its alphabet should be a code', () {
    expect(PcCode.isValid('7LP5-Z27Z-MDNL-NVEP'), isTrue);
    expect(PcCode.isValid(PcCode.development), isTrue);
    for (final text in [
      '',
      '7LP5Z27ZMDNLNVEP',
      '7LP5-Z27Z-MDNL',
      '7LP5-Z27Z-MDNL-NVEP-ABCD',
      '7lp5-z27z-mdnl-nvep',
      '7LP5-Z27Z-MDNL-NVE0',
      '7LP5-Z27Z-MDNL-NVEI',
      '7LP5-Z27Z-MDNL-NVEP\n',
    ]) {
      expect(PcCode.isValid(text), isFalse, reason: text);
    }
  });
}
