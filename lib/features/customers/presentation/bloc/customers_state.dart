part of 'customers_bloc.dart';

@freezed
sealed class CustomersState with _$CustomersState {
  const factory CustomersState.loading() = CustomersLoading;

  const factory CustomersState.failed(String message) = CustomersFailed;

  const factory CustomersState.ready({
    required List<Customer> customers,

    /// Who is looking and what their role allows (BR-110, BR-113): the
    /// buttons follow from it.
    required String? userId,
    required bool mayManage,
    required bool mayVoidOthers,

    /// Whether a payment can be taken or voided now (BR-83); `null` until it
    /// has been read.
    SellingStatus? sellingStatus,
    @Default('') String query,

    /// The customer the detail shows and the arrows move from. `null` means
    /// the first one listed.
    String? selectedId,

    /// The history of the customer shown, `null` until it has been read.
    List<TabMovement>? movements,
    @Default(false) bool isSaving,

    /// A refusal or failure, until the next action.
    String? errorMessage,

    /// The refusal is BR-77, which she may confirm: the void dialog asks.
    @Default(false) bool mayConfirmOverdraw,

    /// What just happened, until the next action.
    String? notice,
  }) = CustomersReady;
}

extension CustomersReadyView on CustomersReady {
  /// The customers whose name holds what she typed.
  List<Customer> get visibleCustomers =>
      customers.where((c) => SearchText.matches(c.name, query)).toList();

  /// The customer the detail shows: the one picked, if still listed, or the
  /// first one.
  Customer? get selected {
    final visible = visibleCustomers;
    for (final customer in visible) {
      if (customer.id == selectedId) return customer;
    }
    return visible.firstOrNull;
  }

  /// What every tab adds up to. A balance in a customer's favour is not taken
  /// off what the others owe.
  int get totalOwed => customers
      .where((c) => c.tabBalance > 0)
      .fold(0, (total, c) => total + c.tabBalance);

  /// Why no payment can be taken now, or `null` when it can (BR-20, BR-76). The
  /// page shows it under the button; the transaction checks again.
  String? get whyNoPayment => switch (sellingStatus) {
    SellingNoOpenSession() => CustomersStrings.noOpenSession,
    SellingEarlierDaySession() => CustomersStrings.earlierDaySession,
    SellingOpen() || null => null,
  };

  bool canVoid(TabMovement movement) =>
      _mayVoid(movement) && !_waitsForClose(movement);

  /// Why [movement], which they could void otherwise, has to wait (BR-76). The
  /// page shows it in place of the button; the transaction checks again.
  String? whyCannotVoid(TabMovement movement) =>
      _mayVoid(movement) && _waitsForClose(movement)
      ? CustomersStrings.voidPaymentEarlierDay
      : null;

  /// An earlier debt is of no session: it never waits (BR-84).
  bool _waitsForClose(TabMovement movement) =>
      movement.isPayment && sellingStatus is SellingEarlierDaySession;

  bool _mayVoid(TabMovement movement) => movement.isVoidableBy(
    userId: userId,
    mayVoidOthers: mayVoidOthers,
    mayManageCustomers: mayManage,
  );
}
