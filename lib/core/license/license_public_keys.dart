/// The developer's public keys, in Base64 — ADR-0043. Each has its private one,
/// which signs the licenses, only on the developer's PC: `tool/license.dart`
/// makes the pair and prints the public one.
///
/// More than one when a key was lost: the old one stays, for the licenses
/// already loaded. Only the new one when a key was copied by someone.
const List<String> licensePublicKeys = [
  'mi4bYUg+PCT18S5Qv0caKNI4nOZgTj2aGjMoS91SPKU=',
];
