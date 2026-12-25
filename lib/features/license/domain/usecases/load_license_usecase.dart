import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/license/license_build.dart';
import 'package:licoreria_system/core/license/license_verifier.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/license/constants/license_strings.dart';
import 'package:licoreria_system/features/license/domain/entities/loaded_license.dart';
import 'package:licoreria_system/features/license/domain/repositories/license_repository.dart';

/// "Cargar licencia" — BR-128. Checks the text before it is kept: that there
/// is one, that it is whole, who signed it, and which PC it is for. That it is
/// not older than the one kept is checked when it is kept.
///
/// **Both roles**: only one that the developer signed is accepted, so it does
/// no harm, and the store is not stuck while the administrator is away.
@injectable
class LoadLicenseUseCase implements UseCase<LoadedLicense, String> {
  const LoadLicenseUseCase(this._licenses, this._build);

  final LicenseRepository _licenses;
  final LicenseBuild _build;

  static const String _context = 'LoadLicenseUseCase';

  /// A message breaks a long line wherever it fits.
  static final RegExp _blanks = RegExp(r'\s');

  @override
  Future<Result<LoadedLicense, AppError>> call(String params) async {
    final text = params.replaceAll(_blanks, '');
    if (text.isEmpty) return _malformed(LicenseStrings.empty);

    final String pcCode;
    switch (await _licenses.readPcCode()) {
      case Success(:final data):
        pcCode = data;
      case Error(:final error):
        return Error(error);
    }
    final verifier = LicenseVerifier(
      publicKeys: _build.publicKeys,
      pcCode: pcCode,
    );
    return switch (await verifier.verify(text)) {
      LicenseMalformed() => _malformed(LicenseStrings.notWhole),
      LicenseBadSignature() => _refused(LicenseStrings.badSignature),
      LicenseOfAnotherPc(:final pc) => _refused(
        LicenseStrings.anotherPc.replaceAll('{code}', pc),
      ),
      LicenseValid(:final license) => await _licenses.keep(text, license),
    };
  }

  static Error<LoadedLicense, AppError> _malformed(String message) => Error(
    AppError.validation(message: message, code: 'license', context: _context),
  );

  static Error<LoadedLicense, AppError> _refused(String message) => Error(
    AppError.business(message: message, code: 'BR-128', context: _context),
  );
}
