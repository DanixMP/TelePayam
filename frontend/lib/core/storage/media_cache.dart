import 'dart:async';

import 'package:drift/drift.dart';
import 'package:university_messenger/core/storage/app_database.dart';

/// Categories used by the local SQLite media cache and the storage charts.
abstract final class MediaCacheKinds {
  static const profile = 'profile';
  static const image = 'image';
  static const video = 'video';
  static const audio = 'audio';
  static const document = 'document';
  static const file = 'file';

  static String fromMetadata({String? kind, String? mime}) {
    final normalizedKind = kind?.toLowerCase();
    final normalizedMime = mime?.toLowerCase() ?? '';
    if (normalizedKind == 'image' ||
        normalizedKind == 'gif' ||
        normalizedMime.startsWith('image/')) {
      return image;
    }
    if (normalizedKind == 'video' || normalizedMime.startsWith('video/')) {
      return video;
    }
    if (normalizedKind == 'audio' ||
        normalizedKind == 'voice' ||
        normalizedMime.startsWith('audio/')) {
      return audio;
    }
    if (normalizedKind == 'document') return document;
    return file;
  }

  static String? mimeFromBytes(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    if (bytes.length >= 6 &&
        bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46) {
      return 'image/gif';
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'image/webp';
    }
    return null;
  }

  static String fromBytes(Uint8List bytes) =>
      mimeFromBytes(bytes)?.startsWith('image/') == true ? image : file;
}

class CachedMediaEntry {
  const CachedMediaEntry({
    required this.id,
    required this.kind,
    required this.size,
    required this.cachedAt,
    this.mime,
    this.originalName,
    this.width,
    this.height,
    this.duration,
    this.data,
  });

  final String id;
  final String kind;
  final String? mime;
  final int size;
  final String? originalName;
  final int? width;
  final int? height;
  final double? duration;
  final Uint8List? data;
  final int cachedAt;

  bool get isImage =>
      mime?.startsWith('image/') == true ||
      kind == MediaCacheKinds.image ||
      kind == MediaCacheKinds.profile;

  bool get isPlayable =>
      mime?.startsWith('video/') == true ||
      mime?.startsWith('audio/') == true ||
      kind == MediaCacheKinds.video ||
      kind == MediaCacheKinds.audio;
}

/// Stores downloaded media bytes and metadata inside the app's SQLite
/// database so messages, profile photos, and attachments work offline.
class MediaCache {
  const MediaCache(this._database);

  final AppDatabase _database;

  Future<CachedMediaEntry?> read(String id, {bool touch = false}) async {
    try {
      final row = await (_database.select(
        _database.cachedMedia,
      )..where((table) => table.id.equals(id))).getSingleOrNull();
      if (row == null) return null;
      if (touch) unawaited(_touch(id));
      return CachedMediaEntry(
        id: row.id,
        kind: row.kind,
        mime: row.mime,
        size: row.size,
        originalName: row.originalName,
        width: row.width,
        height: row.height,
        duration: row.duration,
        data: row.data,
        cachedAt: row.cachedAt,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> store({
    required String id,
    required String kind,
    String? mime,
    int? size,
    String? originalName,
    int? width,
    int? height,
    double? duration,
    Uint8List? data,
  }) async {
    try {
      await put(
        id: id,
        kind: kind,
        mime: mime,
        size: size,
        originalName: originalName,
        width: width,
        height: height,
        duration: duration,
        data: data,
      );
    } catch (_) {
      // A cache failure must never prevent media from loading.
    }
  }

  /// Like [store], but lets storage failures reach the caller.
  Future<void> put({
    required String id,
    required String kind,
    String? mime,
    int? size,
    String? originalName,
    int? width,
    int? height,
    double? duration,
    Uint8List? data,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _database.transaction(() async {
      final existing = await (_database.select(
        _database.cachedMedia,
      )..where((table) => table.id.equals(id))).getSingleOrNull();
      final resolvedKind =
          existing?.kind == MediaCacheKinds.profile &&
              kind != MediaCacheKinds.profile
          ? MediaCacheKinds.profile
          : kind;
      final resolvedData = data ?? existing?.data;
      final resolvedSize = (size != null && size > 0)
          ? size
          : resolvedData?.length ?? existing?.size ?? 0;
      final values = CachedMediaCompanion(
        id: Value(id),
        kind: Value(resolvedKind),
        mime: Value(mime ?? existing?.mime),
        size: Value(resolvedSize),
        originalName: Value(originalName ?? existing?.originalName),
        width: Value(width ?? existing?.width),
        height: Value(height ?? existing?.height),
        duration: Value(duration ?? existing?.duration),
        data: Value(resolvedData),
        cachedAt: Value(existing?.cachedAt ?? now),
        lastAccessedAt: Value(now),
      );
      if (existing == null) {
        await _database.into(_database.cachedMedia).insert(values);
      } else {
        await (_database.update(
          _database.cachedMedia,
        )..where((table) => table.id.equals(id))).write(values);
      }
    });
  }

  Future<void> delete(String id) async {
    try {
      await (_database.delete(
        _database.cachedMedia,
      )..where((table) => table.id.equals(id))).go();
    } catch (_) {}
  }

  Future<void> clear() async {
    try {
      await _database.delete(_database.cachedMedia).go();
    } catch (_) {}
  }

  Future<void> _touch(String id) async {
    try {
      await (_database.update(
        _database.cachedMedia,
      )..where((table) => table.id.equals(id))).write(
        CachedMediaCompanion(
          lastAccessedAt: Value(DateTime.now().millisecondsSinceEpoch),
        ),
      );
    } catch (_) {}
  }
}
