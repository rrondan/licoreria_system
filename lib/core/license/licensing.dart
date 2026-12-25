import 'package:licoreria_system/core/license/license_status.dart';

/// Whether this PC may sell, as the sales and catalog features ask for it —
/// BR-128, ADR-0043.
///
/// **Why this sits in `core/`.** The license feature keeps the license, and a
/// feature never imports another (CLAUDE.md, Architecture). Sales and catalog
/// depend on this contract; license implements it, and the container wires
/// them. Same answer as `ReceiptPrinting`.
abstract interface class Licensing {
  /// Emits when the status changes, by itself: the days go by, a license is
  /// loaded, the clock is corrected. Listening works it out again.
  Stream<LicenseStatus> watchStatus();

  /// The status of this moment, for a command about to be recorded. It always
  /// answers: what cannot be read is a status too.
  Future<LicenseStatus> check();
}
