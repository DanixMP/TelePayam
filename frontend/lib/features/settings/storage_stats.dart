import 'package:drift/drift.dart' show QueryRow;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/storage/app_database.dart';
import 'package:university_messenger/core/storage/media_cache.dart';

enum StorageCategory {
  profileImages,
  images,
  videos,
  audio,
  documents,
  messages,
  chats,
  profiles,
  otherData,
}

class StorageCategoryUsage {
  const StorageCategoryUsage({
    required this.category,
    required this.bytes,
    required this.count,
  });

  final StorageCategory category;
  final int bytes;
  final int count;
}

class StorageUsage {
  const StorageUsage({required this.categories, this.databaseFileBytes});

  static const empty = StorageUsage(categories: []);

  final List<StorageCategoryUsage> categories;
  final int? databaseFileBytes;

  int get totalBytes =>
      categories.fold(0, (total, category) => total + category.bytes);

  int get totalCount =>
      categories.fold(0, (total, category) => total + category.count);

  int countOf(Iterable<StorageCategory> selected) => categories
      .where((item) => selected.contains(item.category))
      .fold(0, (total, item) => total + item.count);

  StorageCategoryUsage usageOf(StorageCategory category) => categories
      .firstWhere(
        (item) => item.category == category,
        orElse: () => StorageCategoryUsage(
          category: category,
          bytes: 0,
          count: 0,
        ),
      );
}

final storageStatsProvider = FutureProvider.autoDispose<StorageUsage>((ref) async {
  ref.watch(authControllerProvider.select((auth) => auth.state.account?.id));
  return StorageStatsReader(ref.watch(appDatabaseProvider)).read();
});

class StorageStatsReader {
  const StorageStatsReader(this._database);

  final AppDatabase _database;

  Future<StorageUsage> read() async {
    final usage = {
      for (final category in StorageCategory.values) category: _CategoryTotal(),
    };

    await _readMedia(usage);
    await _readTextData(usage);
    final databaseFileBytes = await _readDatabaseFileBytes();

    return StorageUsage(
      categories: [
        for (final category in StorageCategory.values)
          StorageCategoryUsage(
            category: category,
            bytes: usage[category]!.bytes,
            count: usage[category]!.count,
          ),
      ],
      databaseFileBytes: databaseFileBytes,
    );
  }

  Future<void> _readMedia(Map<StorageCategory, _CategoryTotal> usage) async {
    try {
      final rows = await _database.customSelect('''
        SELECT kind, COUNT(*) AS item_count,
          COALESCE(SUM(COALESCE(LENGTH(data), 0)), 0) AS byte_count
        FROM cached_media
        WHERE data IS NOT NULL
        GROUP BY kind
      ''').get();
      for (final row in rows) {
        final kind = row.data['kind']?.toString() ?? MediaCacheKinds.file;
        final category = switch (kind) {
          MediaCacheKinds.profile => StorageCategory.profileImages,
          MediaCacheKinds.image => StorageCategory.images,
          MediaCacheKinds.video => StorageCategory.videos,
          MediaCacheKinds.audio => StorageCategory.audio,
          _ => StorageCategory.documents,
        };
        usage[category]!
          ..bytes += _readInt(row.data['byte_count'])
          ..count += _readInt(row.data['item_count']);
      }
    } catch (_) {}
  }

  Future<void> _readTextData(Map<StorageCategory, _CategoryTotal> usage) async {
    try {
      final rows = await _database.customSelect('''
        SELECT COUNT(*) AS item_count,
          COALESCE(SUM(
            COALESCE(LENGTH(COALESCE(body, '')), 0) +
            COALESCE(LENGTH(COALESCE(entities, '')), 0) +
            COALESCE(LENGTH(COALESCE(attachment_ids, '')), 0) +
            COALESCE(LENGTH(COALESCE(reaction_counts, '')), 0) +
            COALESCE(LENGTH(COALESCE(poll, '')), 0) +
            COALESCE(LENGTH(COALESCE(forward_from, '')), 0) +
            COALESCE(LENGTH(COALESCE(reply_to_id, '')), 0) +
            COALESCE(LENGTH(COALESCE(client_message_id, '')), 0)
          ), 0) AS byte_count
        FROM messages
      ''').get();
      _addFirstRow(usage[StorageCategory.messages]!, rows);
    } catch (_) {}

    try {
      final rows = await _database.customSelect('''
        SELECT COUNT(*) AS item_count,
          COALESCE(SUM(
            COALESCE(LENGTH(COALESCE(title, '')), 0) +
            COALESCE(LENGTH(COALESCE(handle, '')), 0) +
            COALESCE(LENGTH(COALESCE(description, '')), 0) +
            COALESCE(LENGTH(COALESCE(last_message_body, '')), 0)
          ), 0) AS byte_count
        FROM conversations
      ''').get();
      _addFirstRow(usage[StorageCategory.chats]!, rows);
    } catch (_) {}

    try {
      final rows = await _database.customSelect('''
        SELECT COUNT(*) AS item_count,
          COALESCE(SUM(
            COALESCE(LENGTH(COALESCE(first_name, '')), 0) +
            COALESCE(LENGTH(COALESCE(last_name, '')), 0) +
            COALESCE(LENGTH(COALESCE(handle, '')), 0) +
            COALESCE(LENGTH(COALESCE(bio, '')), 0) +
            COALESCE(LENGTH(COALESCE(correction_note, '')), 0) +
            COALESCE(LENGTH(COALESCE(profile_details, '')), 0)
          ), 0) AS byte_count
        FROM cached_users
      ''').get();
      _addFirstRow(usage[StorageCategory.profiles]!, rows);
    } catch (_) {}

    try {
      final rows = await _database.customSelect('''
        SELECT
          (SELECT COUNT(*) FROM drafts) +
          (SELECT COUNT(*) FROM outbox) +
          (SELECT COUNT(*) FROM service_requests) +
          (SELECT COUNT(*) FROM sticker_packs) +
          (SELECT COUNT(*) FROM stickers) +
          (SELECT COUNT(*) FROM saved_gifs) +
          (SELECT COUNT(*) FROM members) +
          (SELECT COUNT(*) FROM reactions) AS item_count,
          COALESCE((SELECT SUM(COALESCE(LENGTH(body), 0)) FROM drafts), 0) +
          COALESCE((SELECT SUM(
            COALESCE(LENGTH(payload), 0) +
            COALESCE(LENGTH(COALESCE(last_error, '')), 0)
          ) FROM outbox), 0) +
          COALESCE((SELECT SUM(
            COALESCE(LENGTH(payload), 0) +
            COALESCE(LENGTH(service_type), 0) +
            COALESCE(LENGTH(status), 0)
          ) FROM service_requests), 0) +
          COALESCE((SELECT SUM(COALESCE(LENGTH(title), 0)) FROM sticker_packs), 0) +
          COALESCE((SELECT SUM(COALESCE(LENGTH(COALESCE(emoji, '')), 0)) FROM stickers), 0) +
          COALESCE((SELECT SUM(COALESCE(LENGTH(remote_url), 0)) FROM saved_gifs), 0) +
          COALESCE((SELECT SUM(
            COALESCE(LENGTH(role), 0) + COALESCE(LENGTH(user_id), 0)
          ) FROM members), 0) +
          COALESCE((SELECT SUM(
            COALESCE(LENGTH(emoji), 0) + COALESCE(LENGTH(user_id), 0)
          ) FROM reactions), 0) +
          COALESCE((SELECT SUM(
            COALESCE(LENGTH(key), 0) + COALESCE(LENGTH(value), 0)
          ) FROM app_settings), 0) +
          COALESCE((SELECT SUM(COALESCE(LENGTH(scope), 0)) FROM sync_cursors), 0)
          AS byte_count
      ''').get();
      _addFirstRow(usage[StorageCategory.otherData]!, rows);
    } catch (_) {}
  }

  void _addFirstRow(
    _CategoryTotal target,
    List<QueryRow> rows,
  ) {
    if (rows.isEmpty) return;
    final data = rows.first.data;
    target
      ..bytes += _readInt(data['byte_count'])
      ..count += _readInt(data['item_count']);
  }

  Future<int?> _readDatabaseFileBytes() async {
    try {
      final pageCountRows = await _database.customSelect('PRAGMA page_count').get();
      final pageSizeRows = await _database.customSelect('PRAGMA page_size').get();
      if (pageCountRows.isEmpty || pageSizeRows.isEmpty) return null;
      final pages = _readFirstInt(pageCountRows.first.data);
      final size = _readFirstInt(pageSizeRows.first.data);
      if (pages == null || size == null) return null;
      return pages * size;
    } catch (_) {
      return null;
    }
  }

  int _readInt(Object? value) {
    if (value is num) return value.toInt();
    if (value is BigInt) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  int? _readFirstInt(Map<String, dynamic> data) {
    if (data.isEmpty) return null;
    final value = data.values.first;
    if (value is num) return value.toInt();
    if (value is BigInt) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }
}

class _CategoryTotal {
  int bytes = 0;
  int count = 0;
}
