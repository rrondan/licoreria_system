import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Makes `Documents` a temporary folder until the test ends, so that what the
/// app does at startup can run on real files.
Directory useTemporaryDocuments() {
  const channel = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  final documents = Directory.systemTemp.createTempSync('documents_test');
  messenger.setMockMethodCallHandler(channel, (_) async => documents.path);
  addTearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    documents.deleteSync(recursive: true);
  });
  return documents;
}
