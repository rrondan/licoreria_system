import 'package:licoreria_system/core/license/pc_code.dart';
import 'package:licoreria_system/features/license/domain/repositories/pc_code_reader.dart';

/// Always the same code: off Windows, where nothing is sold, and in a build
/// that was given one for testing (BR-128).
class FixedPcCodeDataSource implements PcCodeReader {
  const FixedPcCodeDataSource([this.code = PcCode.development]);

  final String code;

  @override
  Future<String> read() async => code;
}
