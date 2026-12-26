import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Temporary file the recorder writes into.
Future<String> newVoiceFilePath(String extension) async {
  final root = await getTemporaryDirectory();
  return '${root.path}/voice-${DateTime.now().microsecondsSinceEpoch}.$extension';
}

Future<void> discardVoiceFile(String path) async {
  try {
    await File(path).delete();
  } catch (_) {
    // The OS clears the temporary directory eventually.
  }
}
