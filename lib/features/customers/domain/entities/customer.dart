import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/core/tab/tab_limit.dart';

part 'customer.freezed.dart';

/// Someone the store knows by name, to let them buy on the tab — glossary
/// "Customer", BR-80. Also the row of `customers` (ADR-0023).
@freezed
sealed class Customer with _$Customer {
  const factory Customer({
    required String id,
    required String name,

    /// The DNI. No screen asks for it yet: a Boleta keeps its own (BR-42).
    required String? idNumber,
    required String? phone,

    /// Whether they may take new charges (BR-80). One who may not can still
    /// pay what they owe.
    required bool tabEnabled,

    /// Céntimos, `0` for none. It warns, it does not block (BR-82).
    required int creditLimit,

    /// Céntimos they owe, kept by every tab movement (INV-22). Negative when
    /// it is in their favour (BR-83).
    required int tabBalance,
    required String? notes,
    required int createdAt,
    required int updatedAt,
    required int? deletedAt,
  }) = _Customer;

  const Customer._();

  /// BR-82.
  bool get isOverLimit =>
      TabLimit.isExceeded(balance: tabBalance, limit: creditLimit);
}
