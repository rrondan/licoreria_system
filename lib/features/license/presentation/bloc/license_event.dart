part of 'license_bloc.dart';

@freezed
sealed class LicenseEvent with _$LicenseEvent {
  const factory LicenseEvent.opened() = LicenseOpened;

  const factory LicenseEvent.statusUpdated(LicenseStatus status) =
      LicenseStatusUpdated;

  /// "Copiar código".
  const factory LicenseEvent.codeCopied() = LicenseCodeCopied;

  /// She changed what is in the field: the refusal was about what was there.
  const factory LicenseEvent.textChanged() = LicenseTextChanged;

  /// "Cargar licencia".
  const factory LicenseEvent.loadRequested(String text) = LicenseLoadRequested;

  /// She left the screen: what it said was about then.
  const factory LicenseEvent.messageDismissed() = LicenseMessageDismissed;
}
