import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/constants/payment_strings.dart';
import 'package:licoreria_system/core/utils/day_label.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';

/// The words the sales screen builds from its data: a method's name, how many
/// lines and units, the day a session belongs to.
abstract final class SaleLabels {
  /// How a sale was paid: its one method, or "Mixto" for several (BR-22).
  static String payments(List<SalePayment> payments) => payments.length == 1
      ? PaymentStrings.of(payments.single.method)
      : SalesStrings.methodMixed;

  /// What a customer owes on their tab: "Debe S/ 45.00", "No debe nada", or
  /// what is in their favour (BR-83).
  static String balance(int centimos) => switch (centimos) {
    > 0 => AppStrings.replace(SalesStrings.tabOwes, {
      'amount': Money.format(centimos),
    }),
    0 => SalesStrings.tabOwesNothing,
    _ => AppStrings.replace(SalesStrings.tabInFavour, {
      'amount': Money.format(-centimos),
    }),
  };

  /// Where this sale leaves that balance, once a customer is picked.
  static String balanceAfter(int centimos) => switch (centimos) {
    > 0 => AppStrings.replace(SalesStrings.tabWillOwe, {
      'amount': Money.format(centimos),
    }),
    0 => SalesStrings.tabWillOweNothing,
    _ => AppStrings.replace(SalesStrings.tabWillBeInFavour, {
      'amount': Money.format(-centimos),
    }),
  };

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
