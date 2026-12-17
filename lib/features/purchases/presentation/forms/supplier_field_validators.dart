import 'package:licoreria_system/features/purchases/domain/usecases/supplier_input_rules.dart';

/// The validators of the supplier dialog's fields (ADR-0039), over the use
/// case's own rules: the use case checks again, in case a caller skips the
/// form.
abstract final class SupplierFieldValidators {
  static const String _context = 'SupplierDialog';

  static String? name(String? text) =>
      SupplierInputRules.name(text ?? '', context: _context)?.message;

  static String? ruc(String? text) =>
      SupplierInputRules.ruc(text ?? '', context: _context)?.message;
}
