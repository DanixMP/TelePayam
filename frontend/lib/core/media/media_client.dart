import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_selector/file_selector.dart';
import 'package:university_messenger/core/media/cover_art.dart';
import 'package:university_messenger/core/media/media_save.dart';
import 'package:university_messenger/core/network/api_client.dart';
import 'package:university_messenger/core/network/api_exception.dart';
import 'package:university_messenger/core/storage/media_cache.dart';

class MediaResource {
  const MediaResource({
    required this.id,
    required this.kind,
    required this.mime,
    required this.size,
    required this.status,
    this.originalName,
    this.width,
    this.height,
    this.duration,
    this.waveform = const [],
    this.listened = false,
  });

  factory MediaResource.fromJson(Map<String, dynamic> json) => MediaResource(
    id: json['id'].toString(),
    kind: json['kind']?.toString() ?? 'file',
    mime: json['mime']?.toString() ?? 'application/octet-stream',
    size: (json['size'] as num?)?.toInt() ?? 0,
    status: json['status']?.toString() ?? 'ready',
    originalName: json['original_name']?.toString(),
    width: (json['width'] as num?)?.toInt(),
    height: (json['height'] as num?)?.toInt(),
    duration: (json['duration'] as num?)?.toDouble(),
    waveform: (json['waveform'] as List<dynamic>? ?? const [])
        .map((item) => (item as num).toInt())
        .toList(growable: false),
    listened: json['listened'] == true,
  );

  final String id;
  final String kind;
  final String mime;
  final int size;
  final String status;
  final String? originalName;
  final int? width;
  final int? height;
  final double? duration;

  /// Voice notes only: loudness bars, each 0..31.
  final List<int> waveform;

  /// Voice notes only. For the sender: someone has played it; otherwise: the
  /// signed-in person has.
  final bool listened;

  bool get isImage =>
      mime.startsWith('image/') || kind == 'image' || kind == 'gif';
  bool get isVideo => mime.startsWith('video/') || kind == 'video';
  bool get isVoice => kind == 'voice';
  bool get isAudio =>
      mime.startsWith('audio/') || kind == 'audio' || kind == 'voice';
  bool get isPlayable => isVideo || isAudio;
}

class MediaClient {
  const MediaClient(this._api, [this._cache]);

  final ApiClient _api;
  final MediaCache? _cache;

  Future<MediaResource> upload(
    XFile file, {
    ProgressCallback? onProgress,
    CancelToken? cancelToken,
  }) async {
    final length = await file.length();
    if (length <= 0 || length > 25 * 1024 * 1024) {
      throw const ApiException(
        'file_too_large',
        'File must be non-empty and 25 MB or less',
      );
    }
    final mime = switch (file.name.split('.').last.toLowerCase()) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      'mp4' => 'video/mp4',
      'webm' => 'video/webm',
      'mp3' => 'audio/mpeg',
      'm4a' => 'audio/mp4',
      'ogg' || 'oga' || 'opus' => 'audio/ogg',
      'pdf' => 'application/pdf',
      _ => 'application/octet-stream',
    };
    final response = await _api.dio.post<Map<String, dynamic>>(
      '/media',
      data: FormData.fromMap({
        'file': MultipartFile.fromStream(
          () => file.openRead(),
          length,
          filename: file.name,
          contentType: DioMediaType.parse(mime),
        ),
      }),
      onSendProgress: onProgress,
      cancelToken: cancelToken,
    );
    final resource = MediaResource.fromJson(response.data!);
    await _remember(resource, file.readAsBytes);
    return resource;
  }

  /// Keeps what was just sent, so its message shows without downloading it.
  Future<void> _remember(
    MediaResource resource,
    Future<Uint8List> Function() read,
  ) async {
    final cache = _cache;
    if (cache == null) return;
    try {
      await cache.store(
        id: resource.id,
        kind: MediaCacheKinds.fromMetadata(
          kind: resource.kind,
          mime: resource.mime,
        ),
        mime: resource.mime,
        size: resource.size,
        originalName: resource.originalName,
        width: resource.width,
        height: resource.height,
        duration: resource.duration,
        data: await read(),
      );
    } catch (_) {
      // Only a shortcut: the upload itself succeeded.
    }
  }

  Future<MediaResource> uploadVoice({
    required Uint8List bytes,
    required String mime,
    required double duration,
    required List<int> waveform,
    ProgressCallback? onProgress,
    CancelToken? cancelToken,
  }) async {
    if (bytes.isEmpty || bytes.length > 25 * 1024 * 1024) {
      throw const ApiException(
        'file_too_large',
        'File must be non-empty and 25 MB or less',
      );
    }
    final extension = switch (mime) {
      'audio/ogg' => 'ogg',
      'audio/webm' => 'webm',
      'audio/wav' => 'wav',
      _ => 'm4a',
    };
    final response = await _api.dio.post<Map<String, dynamic>>(
      '/media',
      data: FormData.fromMap({
        'voice': 'true',
        'duration': duration.toStringAsFixed(2),
        'waveform': waveform.join(','),
        'file': MultipartFile.fromBytes(
          bytes,
          filename: 'voice-${DateTime.now().millisecondsSinceEpoch}.$extension',
          contentType: DioMediaType.parse(mime),
        ),
      }),
      onSendProgress: onProgress,
      cancelToken: cancelToken,
    );
    final resource = MediaResource.fromJson(response.data!);
    await _remember(resource, () async => bytes);
    return resource;
  }

  /// Returns whether the note now counts as listened for this person.
  Future<bool> markListened(String mediaId) async {
    final response = await _api.dio.post<Map<String, dynamic>>(
      '/media/$mediaId/listened',
    );
    return response.data?['listened'] == true;
  }

  Future<MediaResource> metadata(String mediaId) async {
    // A file's description never changes, so a downloaded one needs no request.
    final local = await _cache?.read(mediaId);
    if (local != null && local.data != null && local.originalName != null) {
      final resource = _resourceFromEntry(local);
      // Voice notes still ask: waveform and "listened" are not cached.
      // Music asks until its duration is known.
      if (!resource.isVoice && (!resource.isAudio || resource.duration != null)) {
        return resource;
      }
    }
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/media/$mediaId/metadata',
      );
      final resource = MediaResource.fromJson(response.data!);
      await _cache?.store(
        id: mediaId,
        kind: MediaCacheKinds.fromMetadata(
          kind: resource.kind,
          mime: resource.mime,
        ),
        mime: resource.mime,
        size: resource.size,
        originalName: resource.originalName,
        width: resource.width,
        height: resource.height,
        duration: resource.duration,
      );
      return resource;
    } catch (_) {
      final cached = await _cache?.read(mediaId);
      if (cached != null) return _resourceFromEntry(cached);
      rethrow;
    }
  }

  /// The picture embedded in a music file, or null when it has none. A file
  /// already on the device is read there; otherwise only the cover is fetched.
  Future<Uint8List?> cover(String mediaId) async {
    final data = (await _cache?.read(mediaId))?.data;
    final local = data == null ? null : extractCoverArt(data);
    if (local != null) return local;
    try {
      final response = await _api.dio.get<List<int>>(
        '/media/$mediaId/cover',
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(response.data!);
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<Uint8List> download(String mediaId, {String? category}) async {
    final cache = _cache;
    if (cache != null) {
      final cached = await cache.read(mediaId, touch: true);
      final bytes = cached?.data;
      if (bytes != null) return bytes;
    }
    final response = await _api.dio.get<List<int>>(
      '/media/$mediaId',
      options: Options(responseType: ResponseType.bytes),
    );
    final bytes = Uint8List.fromList(response.data!);
    if (cache != null) {
      final existing = await cache.read(mediaId);
      final mime = existing?.mime ?? MediaCacheKinds.mimeFromBytes(bytes);
      final kind =
          category ??
          existing?.kind ??
          MediaCacheKinds.fromMetadata(mime: mime);
      await cache.store(
        id: mediaId,
        kind: kind,
        mime: mime,
        size: bytes.length,
        data: bytes,
      );
    }
    return bytes;
  }

  MediaResource _resourceFromEntry(CachedMediaEntry entry) => MediaResource(
    id: entry.id,
    // The cache files voice notes under audio; the upload name tells them apart.
    listened: true,
    kind: switch (entry.kind) {
      MediaCacheKinds.audio
          when entry.originalName?.startsWith('voice-') ?? false =>
        'voice',
      MediaCacheKinds.profile || MediaCacheKinds.image => 'image',
      MediaCacheKinds.video => 'video',
      MediaCacheKinds.audio => 'audio',
      MediaCacheKinds.document => 'document',
      _ => 'file',
    },
    mime: entry.mime ?? 'application/octet-stream',
    size: entry.size,
    status: 'ready',
    originalName: entry.originalName,
    width: entry.width,
    height: entry.height,
    duration: entry.duration,
  );

  Future<String?> save(
    String mediaId, {
    MediaResource? resource,
    Uint8List? bytes,
    String? fallbackName,
  }) async {
    final metadata = resource ?? await this.metadata(mediaId);
    return saveMediaBytes(
      bytes ??
          await download(
            mediaId,
            category: MediaCacheKinds.fromMetadata(
              kind: metadata.kind,
              mime: metadata.mime,
            ),
          ),
      metadata.originalName ?? fallbackName ?? '${metadata.kind}-$mediaId',
    );
  }
}
