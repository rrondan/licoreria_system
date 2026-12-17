import 'package:licoreria_system/core/ruc/ruc_rules.dart';
import 'package:licoreria_system/features/store/constants/store_strings.dart';
import 'package:licoreria_system/features/store/domain/entities/nrus_category.dart';
import 'package:licoreria_system/features/store/domain/usecases/store_input_rules.dart';

/// The validators of the store form's fields (ADR-0039), over the use case's
/// own rules.
abstract final class StoreFieldValidators {
  static const String _context = 'StoreForm';

  static String? tradeName(String? text) =>
      StoreInputRules.tradeName(text ?? '', context: _context)?.message;

  static String? ruc(String? text) =>
      RucRules.ruc(text ?? '', context: _context)?.message;

  static String? address(String? text) =>
      StoreInputRules.address(text ?? '', context: _context)?.message;

  static String? category(NrusCategory? category) =>
      category == null ? StoreStrings.categoryRequired : null;
}
