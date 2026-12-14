/// The database was last opened by a newer version of the app (ADR-0025).
///
/// This one does not know what changed in it. Drift would run no step and then
/// write this version's lower number, so the next update would repeat a
/// migration on tables that already have it.
class NewerDatabaseException implements Exception {
  const NewerDatabaseException({
    required this.fileVersion,
    required this.appVersion,
  });

  final int fileVersion;
  final int appVersion;

  @override
  String toString() =>
      'The database is at schema $fileVersion and this version of the app '
      'only knows up to $appVersion. Nothing was changed.';
}
