import http from 'node:http';
import { config } from './config.js';
import { liveMaster, livePlaylist, nowPlaying, schedule, nextTimelineAnchors } from './channel.js';

function respond(res, status, body) {
  res.writeHead(status, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' });
  res.end(JSON.stringify(body));
}

export function render(channel, resource, now = Date.now()) {
  if (resource === 'now') return nowPlaying(channel, now);
  if (resource === 'schedule') return schedule(channel, now, now + 86400000);
  if (resource === 'anchors') return nextTimelineAnchors(channel, now);
  if (resource === 'master.m3u8') return liveMaster(channel);
  const rendition = config.renditions.find(r => resource === r.name + '.m3u8');
  if (!rendition) throw new Error('Unknown resource');
  return livePlaylist(channel, rendition.name, now);
}

export function createServer() {
  return http.createServer(async (req, res) => {
    if (req.method !== 'POST' || req.url !== '/render' ||
        req.headers['content-type'] !== 'application/json') return respond(res, 404, {});
    try {
      let body = '';
      req.setEncoding('utf8');
      for await (const chunk of req) {
        body += chunk;
        if (body.length > 1024 * 1024) return respond(res, 413, {});
      }
      const { channel, resource } = JSON.parse(body);
      if (channel.slug !== 'main' || !Object.keys(channel.videos).every(
        id => /^[a-f0-9-]{36}$/.test(id),
      )) return respond(res, 400, {});
      const result = render(channel, resource);
      if (result === null) return respond(res, 503, { error: 'off air' });
      respond(res, 200, result);
    } catch {
      respond(res, 400, { error: 'invalid channel request' });
    }
  });
}

if (import.meta.main) {
  createServer().listen(config.port, '127.0.0.1');
}
