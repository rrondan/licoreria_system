part of 'license_bloc.dart';

@freezed
sealed class LicenseState with _$LicenseState {
  /// Until the code and the status are known.
  const factory LicenseState.loading() = LicenseLoading;

  /// With no code, no license can be checked: there is nothing to do here
  /// until the app is opened again.
  const factory LicenseState.codeUnreadable() = LicenseCodeUnreadable;

  const factory LicenseState.ready({
    required LicenseStatus status,
    required String pcCode,
    @Default(false) bool isCodeCopied,
    @Default(false) bool isLoading,

    /// Why the text was refused, under the field (ADR-0039).
    String? refusal,

    /// The license just loaded, and until when it covers.
    String? notice,
  }) = LicenseReady;
}
