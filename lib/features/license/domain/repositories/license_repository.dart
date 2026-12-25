import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/license/license.dart';
import 'package:licoreria_system/core/license/licensing.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/license/domain/entities/loaded_license.dart';

/// The license of this PC — BR-128, ADR-0043. Checks and loads run one at a
/// time, so a check never writes an old license over a new one.
abstract interface class LicenseRepository implements Licensing {
  /// The code of this PC, which she sends to the developer.
  Future<Result<String, AppError>> readPcCode();

  /// Keeps [text], which says [license] and was already checked. Refused when
  /// it was issued before the one kept, if that one is good.
  Future<Result<LoadedLicense, AppError>> keep(String text, License license);
}
