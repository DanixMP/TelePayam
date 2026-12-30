import http from 'node:http';
import { config } from './config.js';
import { Channels, db } from './db.js';
import { invalidate, liveMaster, livePlaylist, nowPlaying, schedule } from './channel.js';

const version = db.prepare('PRAGMA data_version');
let lastVersion = version.get().data_version;

function respond(res, status, body, type = 'application/json') {
  res.writeHead(status, { 'Content-Type': type, 'Cache-Control': 'no-store' });
  res.end(type === 'application/json' ? JSON.stringify(body) : body);
}

export function createServer() {
  return http.createServer((req, res) => {
    if (req.method !== 'GET') return respond(res, 405, {});
    try {
      const currentVersion = version.get().data_version;
      if (currentVersion !== lastVersion) {
        invalidate();
        lastVersion = currentVersion;
      }
      const channel = Channels.bySlug('main');
      const now = Date.now();
      if (req.url === '/now') return respond(res, 200, nowPlaying(channel, now));
      if (req.url === '/schedule') {
        return respond(res, 200, schedule(channel, now, now + 24 * 3600 * 1000));
      }
      const rendition = config.renditions.find(r => req.url === '/' + r.name + '.m3u8');
      const hls = 'application/vnd.apple.mpegurl';
      if (req.url === '/master.m3u8') return respond(res, 200, liveMaster(channel), hls);
      if (!rendition) return respond(res, 404, {});
      const playlist = livePlaylist(channel, rendition.name, now);
      if (!playlist) return respond(res, 503, { error: 'off air' });
      return respond(res, 200, playlist, hls);
    } catch (error) {
      console.error(error);
      respond(res, 500, {});
    }
  });
}

if (import.meta.main) {
  createServer().listen(config.port, '127.0.0.1');
}
