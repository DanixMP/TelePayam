import 'package:web/web.dart' as web;

/// The browser recorder ignores the path and returns a blob URL.
Future<String> newVoiceFilePath(String extension) async => '';

Future<void> discardVoiceFile(String path) async =>
    web.URL.revokeObjectURL(path);
