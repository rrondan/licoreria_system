part of 'customers_bloc.dart';

@freezed
sealed class CustomersEvent with _$CustomersEvent {
  /// The tab opened: start reading the customers.
  const factory CustomersEvent.started() = CustomersStarted;

  const factory CustomersEvent.customersUpdated(List<Customer> customers) =
      CustomersUpdated;

  /// The history of [customerId], read or changed.
  const factory CustomersEvent.tabUpdated({
    required String customerId,
    required List<TabMovement> movements,
  }) = CustomersTabUpdated;

  const factory CustomersEvent.sellingStatusUpdated(SellingStatus status) =
      CustomersSellingStatusUpdated;

  const factory CustomersEvent.loadFailed() = CustomersLoadFailed;

  const factory CustomersEvent.queryChanged(String query) =
      CustomersQueryChanged;

  /// A customer picked with the mouse.
  const factory CustomersEvent.customerSelected(String customerId) =
      CustomersCustomerSelected;

  /// Up or down in the list.
  const factory CustomersEvent.selectionMoved(int delta) =
      CustomersSelectionMoved;

  /// The customer dialog was confirmed (BR-80, BR-82). [id] is `null` for a
  /// new one.
  const factory CustomersEvent.customerSubmitted({
    required String? id,
    required String name,
    required String phone,
    required bool tabEnabled,
    required int creditLimit,
    required String notes,
  }) = CustomersCustomerSubmitted;

  /// What a customer pays (BR-83).
  const factory CustomersEvent.paymentSubmitted({
    required Customer customer,
    required int amount,
    required PaymentMethod method,
  }) = CustomersPaymentSubmitted;

  /// What a customer owed before the system (BR-84).
  const factory CustomersEvent.priorDebtSubmitted({
    required Customer customer,
    required int amount,
    required String notes,
  }) = CustomersPriorDebtSubmitted;

  /// She confirmed voiding a payment or a prior debt (BR-83, BR-84).
  const factory CustomersEvent.voidSubmitted({
    required String movementId,
    required String reason,
    required bool allowOverdraw,
  }) = CustomersVoidSubmitted;

  /// A dialog already said it, so the screen behind need not.
  const factory CustomersEvent.messageDismissed() = CustomersMessageDismissed;
}
