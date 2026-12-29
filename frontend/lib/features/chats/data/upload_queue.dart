import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart' show CancelToken, ProgressCallback;
import 'package:flutter/foundation.dart';

/// One file or voice note of a message that is still being uploaded.
class UploadItem {
  UploadItem({
    required this.name,
    required this.kind,
    required this.length,
    required this.upload,
    this.read,
    this.duration,
    this.waveform = const [],
  });

  final String name;

  /// 'voice', 'audio', 'image', 'video' or 'file'. Only picks the icon.
  final String kind;
  final Future<int> Function() length;

  /// Uploads the content and returns the media id.
  final Future<String> Function(ProgressCallback onProgress, CancelToken cancel)
  upload;

  /// The local content, for the preview while it is on the way.
  final Future<Uint8List> Function()? read;
  late final Future<Uint8List>? data = read?.call();

  /// Voice notes only.
  final double? duration;
  final List<int> waveform;

  /// From 0 to 1 for this file.
  double progress = 0;

  /// Set once uploaded, so that a retry does not send these bytes again.
  String? mediaId;
  int size = 0;
}

enum UploadPhase { queued, uploading, sending, failed }

class UploadJob {
  UploadJob._({
    required this.id,
    required this.chatId,
    required this.items,
    required this.type,
    required this.caption,
    required this.replyToId,
  });

  final int id;
  final String chatId;
  final List<UploadItem> items;

  /// Message type; for a single file it follows what the server detected.
  String type;
  final String caption;
  final String? replyToId;
  final createdAt = DateTime.now();

  UploadPhase phase = UploadPhase.queued;
  Object? error;

  CancelToken _token = CancelToken();

  List<String> get mediaIds => [for (final item in items) ?item.mediaId];
}

/// Uploads attachments and then sends their message. It lives outside the chat
/// screen, so leaving a chat does not stop an upload. Messages of one chat are
/// sent in the order they were added. Nothing survives closing the app.
class UploadQueue extends ChangeNotifier {
  UploadQueue({required this.send, this.onBusyChanged});

  final Future<void> Function(UploadJob job) send;
  final ValueChanged<bool>? onBusyChanged;

  final _jobs = <UploadJob>[];
  final _tails = <String, Future<void>>{};
  var _nextId = 0;
  var _disposed = false;

  List<UploadJob> jobsFor(String chatId) => [
    for (final job in _jobs)
      if (job.chatId == chatId) job,
  ];

  void add({
    required String chatId,
    required List<UploadItem> items,
    required String type,
    String caption = '',
    String? replyToId,
  }) {
    if (_disposed || items.isEmpty) return;
    final job = UploadJob._(
      id: _nextId++,
      chatId: chatId,
      items: items,
      type: type,
      caption: caption,
      replyToId: replyToId,
    );
    _jobs.add(job);
    onBusyChanged?.call(true);
    notifyListeners();
    _schedule(job);
  }

  void setType(UploadItem item, String type) {
    for (final job in _jobs) {
      if (job.items.contains(item)) job.type = type;
    }
  }

  void retry(int id) {
    final job = _jobs.where((job) => job.id == id).firstOrNull;
    if (job == null || job.phase != UploadPhase.failed) return;
    job
      ..phase = UploadPhase.queued
      ..error = null
      .._token = CancelToken();
    for (final item in job.items) {
      if (item.mediaId == null) item.progress = 0;
    }
    notifyListeners();
    _schedule(job);
  }

  /// Drops a message that has not been handed over for sending yet.
  UploadJob? cancel(int id) {
    final job = _jobs.where((job) => job.id == id).firstOrNull;
    if (job == null || job.phase == UploadPhase.sending) return null;
    job._token.cancel();
    _remove(job);
    return job;
  }

  void _schedule(UploadJob job) {
    final token = job._token;
    _tails[job.chatId] = (_tails[job.chatId] ?? Future<void>.value()).then(
      (_) => _run(job, token),
    );
  }

  Future<void> _run(UploadJob job, CancelToken token) async {
    bool stale() => _disposed || token.isCancelled;
    if (stale()) return;
    try {
      job.phase = UploadPhase.uploading;
      notifyListeners();
      for (final item in job.items) {
        item.size = await item.length();
      }
      notifyListeners();
      for (final item in job.items) {
        if (stale()) return;
        item.mediaId ??= await item.upload((sent, length) {
          if (stale() || length <= 0) return;
          final next = (sent / length).clamp(0, 1).toDouble();
          // One rebuild per percent is enough.
          if (next - item.progress < 0.01 && next < 1) return;
          item.progress = next;
          notifyListeners();
        }, token);
        item.progress = 1;
      }
      if (stale()) return;
      job.phase = UploadPhase.sending;
      notifyListeners();
      await send(job);
      if (!_disposed) _remove(job);
    } catch (error) {
      if (stale()) return;
      job
        ..phase = UploadPhase.failed
        ..error = error;
      notifyListeners();
    }
  }

  void _remove(UploadJob job) {
    if (!_jobs.remove(job)) return;
    notifyListeners();
    if (_jobs.isEmpty) onBusyChanged?.call(false);
  }

  @override
  void dispose() {
    _disposed = true;
    for (final job in _jobs) {
      job._token.cancel();
    }
    _jobs.clear();
    super.dispose();
  }
}
