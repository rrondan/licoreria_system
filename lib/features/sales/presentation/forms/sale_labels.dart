import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/utils/day_label.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/payment_method.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';

/// The words the sales screen builds from its data: a method's name, how many
/// lines and units, the day a session belongs to.
abstract final class SaleLabels {
  static String method(PaymentMethod method) => switch (method) {
    PaymentMethod.cash => SalesStrings.methodCash,
    PaymentMethod.yape => SalesStrings.methodYape,
    PaymentMethod.plin => SalesStrings.methodPlin,
    PaymentMethod.card => SalesStrings.methodCard,
    PaymentMethod.tab => throw StateError('The tab is not offered yet'),
  };

  /// How a sale was paid: its one method, or "Mixto" for several (BR-22).
  static String payments(List<SalePayment> payments) => payments.length == 1
      ? method(payments.single.method)
      : SalesStrings.methodMixed;

  /// "4 líneas · 8 unidades", or "Sin productos".
  static String counts(Cart cart) {
    if (cart.isEmpty) return SalesStrings.noProducts;
    final lines = cart.lines.length;
    final units = cart.unitCount;
    return [
      lines == 1
          ? SalesStrings.linesOne
          : AppStrings.replace(SalesStrings.linesMany, {'lines': '$lines'}),
      units == 1
          ? SalesStrings.unitsOne
          : AppStrings.replace(SalesStrings.unitsMany, {'units': '$units'}),
    ].join(AppStrings.detailSeparator);
  }

  /// Why Cobrar is off with a session of an earlier business day (BR-76):
  /// "de ayer" only when it is, the day otherwise.
  static String earlierDayReason(DateTime businessDay, int daysBehind) =>
      AppStrings.endSentence(
        AppStrings.replace(SalesStrings.reasonEarlierDay, {
          'when': daysBehind == 1
              ? SalesStrings.reasonYesterday
              : AppStrings.replace(SalesStrings.reasonOnDay, {
                  'day': DayLabel.long(businessDay),
                }),
        }),
      ) +
      SalesStrings.reasonEarlierDayRest;
}
