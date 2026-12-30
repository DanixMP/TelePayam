import fs from 'node:fs';
import path from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { config } from './config.js';

fs.mkdirSync(path.dirname(config.dbFile), { recursive: true });

export const db = new DatabaseSync(config.dbFile);
db.exec('PRAGMA journal_mode = WAL; PRAGMA foreign_keys = ON; PRAGMA busy_timeout = 5000;');

db.exec(`
CREATE TABLE IF NOT EXISTS videos (
  id           TEXT PRIMARY KEY,
  title        TEXT NOT NULL,
  description  TEXT NOT NULL DEFAULT '',
  category     TEXT NOT NULL DEFAULT 'عمومی',
  status       TEXT NOT NULL DEFAULT 'uploaded',
  progress     REAL NOT NULL DEFAULT 0,
  duration     REAL NOT NULL DEFAULT 0,
  source_file  TEXT NOT NULL,
  error        TEXT,
  auto_channel TEXT,
  created_at   INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS channels (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  slug         TEXT NOT NULL UNIQUE,
  title        TEXT NOT NULL,
  description  TEXT NOT NULL DEFAULT '',
  epoch_ms     INTEGER NOT NULL,
  seq_offset   INTEGER NOT NULL DEFAULT 0,
  disc_offset  INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS channel_items (
  channel_id   INTEGER NOT NULL REFERENCES channels(id) ON DELETE CASCADE,
  video_id     TEXT NOT NULL REFERENCES videos(id) ON DELETE CASCADE,
  position     INTEGER NOT NULL,
  PRIMARY KEY (channel_id, position)
);
-- Scheduled programmes: a video that airs at a fixed time, interrupting the rotation.
CREATE TABLE IF NOT EXISTS channel_programs (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  channel_id   INTEGER NOT NULL REFERENCES channels(id) ON DELETE CASCADE,
  video_id     TEXT NOT NULL REFERENCES videos(id) ON DELETE CASCADE,
  start_ms     INTEGER NOT NULL,
  created_at   INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS channel_programs_start ON channel_programs (channel_id, start_ms);
`);

const hasChannel = db.prepare('SELECT 1 FROM channels LIMIT 1').get();
if (!hasChannel) {
  db.prepare('INSERT INTO channels (slug, title, description, epoch_ms) VALUES (?, ?, ?, ?)')
    .run('main', 'TelePayam TV', 'شبکهٔ دانشگاه', Date.now());
}

export const Videos = {
  all: () => db.prepare('SELECT * FROM videos ORDER BY created_at DESC').all(),
  ready: () => db.prepare("SELECT * FROM videos WHERE status = 'ready' ORDER BY created_at DESC").all(),
  get: (id) => db.prepare('SELECT * FROM videos WHERE id = ?').get(id),
  pending: () => db.prepare("SELECT * FROM videos WHERE status = 'uploaded' ORDER BY created_at").all(),
  insert: (v) => db.prepare(
    'INSERT INTO videos (id, title, description, category, source_file, auto_channel, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
  ).run(v.id, v.title, v.description, v.category, v.source_file, v.auto_channel || null, Date.now()),
  update(id, fields) {
    const keys = Object.keys(fields);
    if (!keys.length) return;
    const sql = `UPDATE videos SET ${keys.map((k) => `${k} = ?`).join(', ')} WHERE id = ?`;
    db.prepare(sql).run(...keys.map((k) => fields[k]), id);
  },
  remove: (id) => db.prepare('DELETE FROM videos WHERE id = ?').run(id),
};

export const Programs = {
  forChannel: (channelId) => db.prepare(
    'SELECT * FROM channel_programs WHERE channel_id = ? ORDER BY start_ms, id',
  ).all(channelId),
  get: (id) => db.prepare('SELECT * FROM channel_programs WHERE id = ?').get(id),
  insert: (channelId, videoId, startMs) => db.prepare(
    'INSERT INTO channel_programs (channel_id, video_id, start_ms, created_at) VALUES (?, ?, ?, ?)',
  ).run(channelId, videoId, startMs, Date.now()).lastInsertRowid,
  remove: (id) => db.prepare('DELETE FROM channel_programs WHERE id = ?').run(id),
};

export const Channels = {
  all: () => db.prepare('SELECT * FROM channels ORDER BY id').all(),
  bySlug: (slug) => db.prepare('SELECT * FROM channels WHERE slug = ?').get(slug),
  itemIds: (channelId) => db.prepare(
    'SELECT video_id FROM channel_items WHERE channel_id = ? ORDER BY position',
  ).all(channelId).map((r) => r.video_id),
  channelsContaining: (videoId) => db.prepare(
    'SELECT DISTINCT c.* FROM channels c JOIN channel_items i ON i.channel_id = c.id WHERE i.video_id = ?',
  ).all(videoId),
  channelsScheduling: (videoId) => db.prepare(
    'SELECT DISTINCT c.* FROM channels c JOIN channel_programs p ON p.channel_id = c.id WHERE p.video_id = ?',
  ).all(videoId),
  setAnchors(channelId, timeline) {
    db.prepare('UPDATE channels SET epoch_ms = ?, seq_offset = ?, disc_offset = ? WHERE id = ?')
      .run(timeline.epoch_ms, timeline.seq_offset, timeline.disc_offset, channelId);
  },
  setItems(channelId, videoIds, timeline) {
    db.exec('BEGIN');
    try {
      db.prepare('DELETE FROM channel_items WHERE channel_id = ?').run(channelId);
      const ins = db.prepare('INSERT INTO channel_items (channel_id, video_id, position) VALUES (?, ?, ?)');
      videoIds.forEach((vid, i) => ins.run(channelId, vid, i));
      db.prepare('UPDATE channels SET epoch_ms = ?, seq_offset = ?, disc_offset = ? WHERE id = ?')
        .run(timeline.epoch_ms, timeline.seq_offset, timeline.disc_offset, channelId);
      db.exec('COMMIT');
    } catch (e) {
      db.exec('ROLLBACK');
      throw e;
    }
  },
};
