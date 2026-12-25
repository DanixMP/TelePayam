import 'dart:typed_data';

import 'package:university_messenger/core/storage/media_cache.dart';

/// Keeps the user's custom chat background in the local media cache.
class ChatBackgroundStore {
  const ChatBackgroundStore(this._cache);

  static const customId = 'settings.chat-background.custom';

  final MediaCache _cache;

  Future<Uint8List?> readCustom() async {
    final entry = await _cache.read(customId);
    return entry?.data;
  }

  Future<void> saveCustom(Uint8List bytes) async {
    if (bytes.isEmpty) {
      throw const FormatException('The image is empty.');
    }
    final mime = MediaCacheKinds.mimeFromBytes(bytes);
    if (mime == null || !mime.startsWith('image/')) {
      throw const FormatException('Unsupported image format.');
    }
    await _cache.put(
      id: customId,
      kind: MediaCacheKinds.image,
      mime: mime,
      size: bytes.length,
      data: bytes,
    );
  }

  Future<void> removeCustom() => _cache.delete(customId);
}
