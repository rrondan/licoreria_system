import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:licoreria_system/core/license/license.dart';
import 'package:licoreria_system/core/license/license_codec.dart';
import 'package:licoreria_system/core/license/license_period.dart';
import 'package:licoreria_system/core/license/pc_code.dart';

/// Why a command was not done. Its text is all that is printed, so **it never
/// carries what a file holds**: one of them is the private key.
class _Refusal implements Exception {
  const _Refusal(this.message);

  final String message;
}

/// `tool/license.dart`, with its folder, its clock and its output handed in.
class LicenseTool {
  const LicenseTool({required this.home, required this.now, required this.say});

  /// The user's folder, where the keys go unless `--dir` says another.
  final Directory home;
  final DateTime Function() now;
  final void Function(String line) say;

  static const String _folderName = 'licoreria-licencias';
  static const String _keyName = 'private.key';
  static const String _issuedName = 'issued.csv';
  static const String _issuedHeader = 'issued_at,pc,until,note\n';
  static const int _keyLength = 32;
  static const int _trialMonths = 3;
  static const int _yearMonths = 12;

  static const String _usage =
      'Usage:\n'
      '  keys [--dir <folder>]\n'
      '  issue --pc <code> (--trial | --year | --until <yyyy-MM-dd>) '
      '[--note <text>] [--dir <folder>]';

  /// Answers the exit code: 0 when it was done.
  Future<int> run(List<String> arguments) async {
    try {
      switch (arguments) {
        case ['keys', ...final rest]:
          await _createKeys(_optionsOf(rest, values: const {'dir'}));
        case ['issue', ...final rest]:
          await _issue(
            _optionsOf(
              rest,
              values: const {'pc', 'until', 'note', 'dir'},
              flags: const {'trial', 'year'},
            ),
          );
        case _:
          throw const _Refusal(_usage);
      }
      return 0;
    } on _Refusal catch (refusal) {
      say(refusal.message);
    } on FileSystemException catch (exception) {
      // It names the file and the reason, never what is in it.
      say('$exception');
    }
    return 1;
  }

  Future<void> _createKeys(Map<String, String> options) async {
    final folder = _folderOf(options);
    final file = File(_in(folder, _keyName));
    if (file.existsSync()) {
      throw _Refusal('${file.path} exists already. It is never replaced.');
    }
    final pair = await Ed25519().newKeyPair();
    final seed = await pair.extractPrivateKeyBytes();
    final public = await pair.extractPublicKey();
    folder.createSync(recursive: true);
    file
      ..createSync(exclusive: true)
      ..writeAsStringSync('${base64.encode(seed)}\n', flush: true);
    say('Private key: ${file.path}');
    say('Copy that folder to a second safe place, and show it to nobody.');
    say('Public key, for the app: ${base64.encode(public.bytes)}');
  }

  Future<void> _issue(Map<String, String> options) async {
    final pc = options['pc']?.trim() ?? '';
    if (!PcCode.isValid(pc)) {
      throw const _Refusal('--pc takes a code like ABCD-EFGH-JKLM-NPQR.');
    }
    final terms = ['trial', 'year', 'until'].where(options.containsKey);
    if (terms.length != 1) {
      throw const _Refusal('Say one of --trial, --year or --until.');
    }
    final folder = _folderOf(options);
    final keys = await _readKeys(folder);
    final issued = File(_in(folder, _issuedName));
    final issuedAt = now();
    final license = License(
      pc: pc,
      issuedAt: issuedAt.toUtc(),
      until: switch (terms.single) {
        'trial' => LicensePeriod.addMonths(_dayOf(issuedAt), _trialMonths),
        'year' => _yearAfter(_lastUntil(issued, pc), _dayOf(issuedAt)),
        _ => _parseUntil(options['until']!),
      },
    );
    final text = await LicenseCodec.write(license, keys);
    // Before it is printed: the next year is counted from this row.
    _note(issued, license, options['note'] ?? '');
    say('For $pc, until ${LicenseCodec.formatDay(license.until)}:');
    say(text);
  }

  /// A year more than the old date, also during its grace: those days were
  /// used. After it, a year from today: days without selling are not.
  static DateTime _yearAfter(DateTime until, DateTime today) =>
      LicensePeriod.addMonths(
        today.isAfter(LicensePeriod.lastGraceDay(until)) ? today : until,
        _yearMonths,
      );

  static DateTime _dayOf(DateTime moment) =>
      DateTime(moment.year, moment.month, moment.day);

  static DateTime _parseUntil(String text) {
    try {
      return LicenseCodec.parseDay(text);
    } on FormatException {
      throw const _Refusal('--until takes a day that exists, as 2027-03-25.');
    }
  }

  static Future<SimpleKeyPair> _readKeys(Directory folder) async {
    final file = File(_in(folder, _keyName));
    if (!file.existsSync()) {
      throw _Refusal('There is no $_keyName in ${folder.path}.');
    }
    final List<int> seed;
    try {
      seed = base64.decode(file.readAsStringSync().trim());
    } on FormatException {
      // Without the exception, which quotes the text: it is the key.
      throw _Refusal('${file.path} is damaged.');
    }
    if (seed.length != _keyLength) throw _Refusal('${file.path} is damaged.');
    return Ed25519().newKeyPairFromSeed(seed);
  }

  /// The last day of the license issued last to [pc].
  static DateTime _lastUntil(File issued, String pc) {
    final rows = issued.existsSync()
        ? _rowsOf(issued.readAsStringSync())
              .where((row) => row.length > 2 && row[1] == pc)
        : const <List<String>>[];
    if (rows.isEmpty) {
      throw _Refusal('No license was issued to $pc. Use --until.');
    }
    try {
      return LicenseCodec.parseDay(rows.last[2]);
    } on FormatException {
      throw _Refusal(
        'The last row of $pc in ${issued.path} has no readable day. '
        'Use --until.',
      );
    }
  }

  static void _note(File issued, License license, String note) {
    final before = issued.existsSync() ? issued.readAsStringSync() : '';
    final seconds = license.issuedAt.toIso8601String().split('.').first;
    final row = [
      '${seconds}Z',
      license.pc,
      LicenseCodec.formatDay(license.until),
      _quoted(note),
    ].join(',');
    issued.writeAsStringSync(
      '${before.isEmpty ? _issuedHeader : ''}'
      '${before.isEmpty || before.endsWith('\n') ? '' : '\n'}'
      '$row\n',
      mode: FileMode.append,
      flush: true,
    );
  }

  static String _quoted(String text) => text.contains(RegExp('[",\r\n]'))
      ? '"${text.replaceAll('"', '""')}"'
      : text;

  /// The rows of a CSV, where a quoted field may have commas and line breaks.
  static List<List<String>> _rowsOf(String csv) {
    final rows = <List<String>>[];
    var row = <String>[];
    final field = StringBuffer();
    var isQuoted = false;
    void endField() {
      row.add(field.toString());
      field.clear();
    }

    for (var at = 0; at < csv.length; at++) {
      final character = csv[at];
      if (character == '"') {
        if (isQuoted && at + 1 < csv.length && csv[at + 1] == '"') {
          field.write('"');
          at++;
        } else {
          isQuoted = !isQuoted;
        }
      } else if (isQuoted) {
        field.write(character);
      } else if (character == ',') {
        endField();
      } else if (character == '\n') {
        endField();
        rows.add(row);
        row = [];
      } else if (character != '\r') {
        field.write(character);
      }
    }
    if (field.isNotEmpty || row.isNotEmpty) {
      endField();
      rows.add(row);
    }
    return rows;
  }

  /// `--name value` for each of [values], `--name` alone for each of [flags].
  static Map<String, String> _optionsOf(
    List<String> arguments, {
    required Set<String> values,
    Set<String> flags = const {},
  }) {
    final options = <String, String>{};
    for (var at = 0; at < arguments.length; at++) {
      final name = arguments[at].startsWith('--')
          ? arguments[at].substring(2)
          : '';
      if (options.containsKey(name)) throw const _Refusal(_usage);
      if (flags.contains(name)) {
        options[name] = '';
      } else if (values.contains(name) && at + 1 < arguments.length) {
        options[name] = arguments[++at];
      } else {
        throw const _Refusal(_usage);
      }
    }
    return options;
  }

  /// Refuses a folder inside a repository: a key there is one commit away from
  /// being public.
  Directory _folderOf(Map<String, String> options) {
    final chosen = switch (options['dir']) {
      final path? => Directory(path),
      null => Directory(_in(home, _folderName)),
    };
    final folder = Directory.fromUri(chosen.absolute.uri.normalizePath());
    if (_isInRepository(folder)) {
      throw _Refusal(
        '${folder.path} is inside a git repository. Choose another folder.',
      );
    }
    return folder;
  }

  static bool _isInRepository(Directory folder) {
    var current = folder;
    var isReal = false;
    while (true) {
      // The rest of the way up is that of the folder a link points to.
      if (!isReal && current.existsSync()) {
        current = Directory(current.resolveSymbolicLinksSync());
        isReal = true;
      }
      // A folder in a clone, and a file in a worktree.
      if (FileSystemEntity.typeSync(_in(current, '.git')) !=
          FileSystemEntityType.notFound) {
        return true;
      }
      final parent = current.parent;
      if (parent.path == current.path) return false;
      current = parent;
    }
  }

  static String _in(Directory folder, String name) =>
      folder.path.endsWith(Platform.pathSeparator) || folder.path.endsWith('/')
      ? '${folder.path}$name'
      : '${folder.path}${Platform.pathSeparator}$name';
}
