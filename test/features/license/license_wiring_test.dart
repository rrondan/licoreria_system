import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/core/license/license_build.dart';
import 'package:licoreria_system/core/license/license_public_keys.dart';
import 'package:licoreria_system/core/license/licensing.dart';
import 'package:licoreria_system/core/logging/app_logger.dart';
import 'package:licoreria_system/features/license/domain/repositories/license_repository.dart';

import '../../support/documents_folder.dart';

/// The container of the app, over a temporary folder.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('BR-128: selling and the Licencia screen should ask the same '
      'license, checked with the real keys', () async {
    useTemporaryDocuments();
    await configureDependencies();
    addTearDown(() async {
      await getIt<AppLogger>().pendingWrites;
      await getIt<AppDatabase>().close();
      await getIt.reset();
    });

    expect(getIt<Licensing>(), same(getIt<LicenseRepository>()));
    expect(getIt<LicenseBuild>().publicKeys, licensePublicKeys);
    expect((await getIt<Licensing>().check()).sells, isFalse);
  });
}
