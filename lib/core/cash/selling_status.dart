import 'package:freezed_annotation/freezed_annotation.dart';

part 'selling_status.freezed.dart';

/// Whether a sale can be recorded right now — BR-20 and BR-76. A tab payment
/// follows the same rule (BR-83), so the customers feature reads it too.
///
/// An enum until 2026-12-10. The sales screen redesign names the earlier
/// session's business day in its notice ("La caja abierta es del miércoles 9
/// dic."), so that case carries the day.
@freezed
sealed class SellingStatus with _$SellingStatus {
  /// There is an open session of the current business day.
  const factory SellingStatus.open() = SellingOpen;

  /// No session is open: no selling (BR-20).
  const factory SellingStatus.noOpenSession() = SellingNoOpenSession;

  /// The open session belongs to an earlier business day: it is closed first
  /// (BR-76). [businessDay] is that session's business day (ADR-0030), the
  /// local date with the time zeroed; [daysBehind] how many business days
  /// before today it is, so 1 can say "de ayer" and nothing else does.
  const factory SellingStatus.earlierDaySession({
    required DateTime businessDay,
    required int daysBehind,
  }) = SellingEarlierDaySession;
}
