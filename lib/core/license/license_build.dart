import 'package:licoreria_system/core/database/seeds/demo_seed.dart';
import 'package:licoreria_system/core/license/license_public_keys.dart';

/// What the way the app was compiled says about the license — BR-128.
///
/// **A release build always needs one**, also a demo, and ignores the code and
/// the key of the tests: the installer packs only release builds, so none can
/// have the check off.
class LicenseBuild {
  const LicenseBuild({
    required this.isRelease,
    required this.isDemo,
    required this.testPcCode,
    required this.testPublicKey,
  });

  /// This build. `dart.vm.product` is Flutter's `kReleaseMode`, without
  /// Flutter.
  static const LicenseBuild current = LicenseBuild(
    isRelease: bool.fromEnvironment('dart.vm.product'),
    isDemo: DemoSeed.isDemoBuild,
    testPcCode: String.fromEnvironment('LICENSE_PC_CODE'),
    testPublicKey: String.fromEnvironment('LICENSE_PUBLIC_KEY'),
  );

  final bool isRelease;
  final bool isDemo;

  /// `--dart-define=LICENSE_PC_CODE=<code>`; empty when it is not given.
  final String testPcCode;

  /// `--dart-define=LICENSE_PUBLIC_KEY=<Base64>`; empty when it is not given.
  final String testPublicKey;

  bool get needsLicense => isRelease || !isDemo;

  /// The code to use in place of the PC's, if any.
  String? get pcCode => isRelease || testPcCode.isEmpty ? null : testPcCode;

  List<String> get publicKeys =>
      isRelease || testPublicKey.isEmpty ? licensePublicKeys : [testPublicKey];
}
