import 'dart:async';

import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/license/license_status.dart';
import 'package:licoreria_system/core/license/licensing.dart';
import 'package:licoreria_system/features/license/data/datasources/license_file_data_source.dart';
import 'package:licoreria_system/features/license/data/datasources/license_local_data_source.dart';
import 'package:licoreria_system/features/license/domain/entities/stored_license.dart';
import 'package:licoreria_system/features/license/domain/repositories/license_repository.dart';
import 'package:licoreria_system/features/license/domain/repositories/pc_code_reader.dart';
import 'package:licoreria_system/features/license/domain/usecases/load_license_usecase.dart';
import 'package:mocktail/mocktail.dart';

import 'license_fixtures.dart';

/// A PC that sells, for every test that is not about the license (BR-128).
/// [status] changes it, and whoever is watching hears of it.
class FakeLicensing implements Licensing {
  FakeLicensing([LicenseStatus? status])
    : _status = status ?? LicenseStatus.active(until: DateTime(2030));

  final StreamController<LicenseStatus> _changes = StreamController.broadcast(
    sync: true,
  );
  LicenseStatus _status;

  /// How many commands asked.
  int checks = 0;

  set status(LicenseStatus status) {
    _status = status;
    _changes.add(status);
  }

  @override
  Future<LicenseStatus> check() async {
    checks++;
    return _status;
  }

  @override
  Stream<LicenseStatus> watchStatus() => Stream.multi((listener) {
    listener.add(_status);
    final changes = _changes.stream.listen(listener.add);
    listener.onCancel = changes.cancel;
  });
}

/// `license.txt` in memory.
class FakeLicenseFile implements LicenseFileDataSource {
  StoredLicense? stored;
  AppError? readFailure;
  AppError? writeFailure;
  int reads = 0;
  int writes = 0;

  /// While it is set, a read waits for it.
  Completer<void>? readGate;

  @override
  Future<StoredLicense?> read() async {
    reads++;
    final current = stored;
    await readGate?.future;
    if (readFailure case final failure?) throw failure;
    return current;
  }

  @override
  Future<void> write(StoredLicense license) async {
    if (writeFailure case final failure?) throw failure;
    writes++;
    stored = license;
  }
}

class FakePcCodeReader implements PcCodeReader {
  AppError? failure;

  @override
  Future<String> read() async {
    if (failure case final failure?) throw failure;
    return testPcCode;
  }
}

/// The cutoff at 05:00, unless a test sets a failure.
class FakeLicenseDatabase extends Fake implements LicenseLocalDataSource {
  AppError? failure;

  @override
  Future<int> cutoffMinutes() async {
    if (failure case final failure?) throw failure;
    return 300;
  }
}

class MockLicenseRepository extends Mock implements LicenseRepository {}

class MockLoadLicenseUseCase extends Mock implements LoadLicenseUseCase {}
