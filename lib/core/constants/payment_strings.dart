import 'package:licoreria_system/core/payments/payment_method.dart';

/// The name of each payment method, as every screen shows it — ADR-0012.
abstract final class PaymentStrings {
  static const String cash = 'Efectivo';
  static const String yape = 'Yape';
  static const String plin = 'Plin';
  static const String card = 'Tarjeta';
  static const String tab = 'Fiado';

  static String of(PaymentMethod method) => switch (method) {
    PaymentMethod.cash => cash,
    PaymentMethod.yape => yape,
    PaymentMethod.plin => plin,
    PaymentMethod.card => card,
    PaymentMethod.tab => tab,
  };
}
