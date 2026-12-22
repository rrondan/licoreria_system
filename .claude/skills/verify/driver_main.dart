// Verification only: the real app, its documents folder and preferences moved
// to the scratchpad, driven from inside through a loopback HTTP server.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/main.dart' as app;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const root = String.fromEnvironment('VROOT');

/// With the separators of the system, as the real one answers: Explorer opens
/// Documents when it is given a path that mixes `/` and `\`.
final data = '$root/data'.replaceAll('/', Platform.pathSeparator);

class _Paths extends PathProviderPlatform {
  @override
  Future<String?> getApplicationDocumentsPath() async => data;
  @override
  Future<String?> getApplicationSupportPath() async => data;
  @override
  Future<String?> getTemporaryPath() async => data;
}

final keys = {
  for (final k in LogicalKeyboardKey.knownLogicalKeys) k.keyLabel.toLowerCase(): k,
};

Finder byText(String t) {
  final exact = find.text(t).hitTestable();
  return exact.evaluate().isNotEmpty ? exact : find.textContaining(t).hitTestable();
}

Future<String> run(List<String> a) async {
  final c = LiveWidgetController(WidgetsBinding.instance);
  switch (a[0]) {
    case 'tap':
      final f = byText(a[1]);
      if (f.evaluate().isEmpty) return 'NOT FOUND ${a[1]}';
      await c.tap(a.length > 2 ? f.at(int.parse(a[2])) : f.first);
    case 'type':
      // Into the field with that label, or the focused one for "*".
      EditableTextState? s;
      if (a[1] == '*') {
        s = FocusManager.instance.primaryFocus?.context
            ?.findAncestorStateOfType<EditableTextState>();
      } else {
        final f = find.descendant(
            of: find.widgetWithText(TextField, a[1]),
            matching: find.byType(EditableText));
        if (f.evaluate().isEmpty) return 'NO FIELD ${a[1]}';
        s = (f.evaluate().first as StatefulElement).state as EditableTextState;
        s.requestKeyboard();
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      if (s == null) return 'NO FOCUSED FIELD';
      s.updateEditingValue(TextEditingValue(
          text: a[2], selection: TextSelection.collapsed(offset: a[2].length)));
    case 'key':
      final k = keys[a[1].toLowerCase()];
      if (k == null) return 'NO KEY';
      final p = PhysicalKeyboardKey.knownPhysicalKeys.firstWhere(
          (p) => p.debugName?.toLowerCase() == a[1].toLowerCase(),
          orElse: () => PhysicalKeyboardKey.f24);
      final t = Duration(milliseconds: DateTime.now().millisecondsSinceEpoch);
      final e = KeyDownEvent(physicalKey: p, logicalKey: k, timeStamp: t);
      HardwareKeyboard.instance.handleKeyEvent(e);
      // ignore: deprecated_member_use
      final h = ServicesBinding.instance.keyEventManager.keyMessageHandler;
      // ignore: deprecated_member_use
      final handled = h?.call(KeyMessage([e], null)) ?? false;
      HardwareKeyboard.instance.handleKeyEvent(
          KeyUpEvent(physicalKey: p, logicalKey: k, timeStamp: t));
      // What the Windows text plugin does with an Enter nobody handled.
      if (!handled && a[1].toLowerCase() == 'enter') {
        FocusManager.instance.primaryFocus?.context
            ?.findAncestorStateOfType<EditableTextState>()
            ?.performAction(TextInputAction.done);
      }
    case 'shot':
      // The name goes into a path, and the port answers to any page in a
      // browser on this machine: letters, digits, `_` and `-` only (audit of
      // PR #16, S4).
      if (a.length < 2 || !RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(a[1])) {
        return 'BAD SHOT NAME';
      }
    case 'text':
      break;
  }
  await Future<void>.delayed(const Duration(milliseconds: 700));
  if (a[0] == 'shot') {
    final v = RendererBinding.instance.renderViews.first;
    // ignore: invalid_use_of_protected_member
    final layer = v.debugLayer! as OffsetLayer;
    final img = await layer.toImage(Offset.zero & v.flutterView.physicalSize);
    final b = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$root/shots/${a[1]}.png').writeAsBytesSync(b!.buffer.asUint8List());
    return 'shot ${img.width}x${img.height}';
  }
  final out = <String>[];
  for (final e in find.byType(RichText).hitTestable().evaluate()) {
    out.add((e.widget as RichText).text.toPlainText());
  }
  for (final e in find.byType(EditableText).hitTestable().evaluate()) {
    out.add('[${(e.widget as EditableText).controller.text}]');
  }
  return out.where((s) => s.trim().isNotEmpty && s.codeUnitAt(0) < 0xE000).join(' | ');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  PathProviderPlatform.instance = _Paths();
  SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 8791);
  server.listen((r) async {
    String res;
    // A browser names the page it posts from: no web page drives the app.
    if (r.headers['origin'] != null) {
      r.response.statusCode = HttpStatus.forbidden;
      await r.response.close();
      return;
    }
    try {
      final body = await utf8.decodeStream(r);
      res = await run(body.trim().split('~'));
    } catch (e) {
      res = 'ERR $e';
    }
    r.response.headers.contentType = ContentType('text', 'plain', charset: 'utf-8');
    r.response.write(res);
    await r.response.close();
  });
  await app.main();
}
