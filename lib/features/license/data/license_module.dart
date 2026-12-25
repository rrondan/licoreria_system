import 'dart:io';

import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/license/license_build.dart';
import 'package:licoreria_system/core/license/licensing.dart';
import 'package:licoreria_system/features/license/data/datasources/fixed_pc_code_data_source.dart';
import 'package:licoreria_system/features/license/data/datasources/license_file_data_source.dart';
import 'package:licoreria_system/features/license/data/datasources/windows_pc_code_data_source.dart';
import 'package:licoreria_system/features/license/domain/repositories/license_repository.dart';
import 'package:licoreria_system/features/license/domain/repositories/pc_code_reader.dart';
import 'package:path_provider/path_provider.dart';

/// Where the license is kept, and which code this PC has: Windows' own, or
/// always the same one off Windows and in a build given one (ADR-0028).
@module
abstract class LicenseModule {
  LicenseBuild get build => LicenseBuild.current;

  @lazySingleton
  LicenseFileDataSource get file =>
      const LicenseFileDataSource(getApplicationSupportDirectory);

  @lazySingleton
  PcCodeReader pcCode(LicenseBuild build) => switch (build.pcCode) {
    final code? => FixedPcCodeDataSource(code),
    null when Platform.isWindows => const WindowsPcCodeDataSource(),
    null => const FixedPcCodeDataSource(),
  };

  /// The one instance, as sales and catalog see it.
  @lazySingleton
  Licensing licensing(LicenseRepository licenses) => licenses;
}
