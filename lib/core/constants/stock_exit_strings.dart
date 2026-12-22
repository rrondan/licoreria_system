import 'package:licoreria_system/core/inventory/stock_exit_type.dart';

/// The name of each stock exit, as every screen shows it — ADR-0012.
abstract final class StockExitStrings {
  static const String shrinkage = 'Merma';
  static const String ownUse = 'Autoconsumo';
  static const String externalWithdrawal = 'Salida externa';

  static String of(StockExitType type) => switch (type) {
    StockExitType.shrinkage => shrinkage,
    StockExitType.ownUse => ownUse,
    StockExitType.externalWithdrawal => externalWithdrawal,
  };
}
