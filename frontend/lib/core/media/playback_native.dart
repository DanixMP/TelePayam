import 'dart:io';
import 'dart:typed_data';

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:university_messenger/core/media/playback_source.dart';
import 'package:video_player/video_player.dart';

bool get supportsExternalPlayback => Platform.isWindows || Platform.isLinux;

Future<PlaybackSource> preparePlayback(Uint8List bytes, String mime) async {
  if (Platform.isLinux) throw UnsupportedError('In-app playback unavailable');
  final file = await _writePlaybackFile(bytes, mime);
  return (
    player: VideoPlayerController.file(file),
    release: () => file.parent.delete(recursive: true),
  );
}

Future<void> openExternalPlayback(Uint8List bytes, String mime) async {
  if (!supportsExternalPlayback) {
    throw UnsupportedError('System player unavailable');
  }
  final file = await _writePlaybackFile(bytes, mime);
  try {
    final result = await OpenFilex.open(file.path, type: mime);
    if (result.type != ResultType.done) throw StateError(result.message);
    // Keep the temporary file while the OS player can still be reading it.
  } catch (_) {
    await file.parent.delete(recursive: true);
    rethrow;
  }
}

Future<File> _writePlaybackFile(Uint8List bytes, String mime) async {
  // Derive the local filename from supported media types, not the attachment name.
  final ext = const {
    'video/mp4': 'mp4',
    'video/webm': 'webm',
    'audio/mp4': 'm4a',
    'audio/mpeg': 'mp3',
    'audio/ogg': 'ogg',
    'audio/webm': 'webm',
  }[mime];
  if (ext == null) throw const FormatException('Unsupported media format');
  final root = await getTemporaryDirectory();
  final dir = await root.createTemp('messenger-play-');
  final file = File('${dir.path}/clip.$ext');
  try {
    await file.writeAsBytes(bytes, flush: true);
    return file;
  } catch (_) {
    await dir.delete(recursive: true);
    rethrow;
  }
}
