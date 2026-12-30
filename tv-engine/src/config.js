import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(here, '..', '..');
const env = process.env;

const dataDir = path.resolve(env.TV_DATA_DIR || path.join(repoRoot, 'backend', 'var', 'tv-engine'));

export const config = {
  port: Number(env.TV_PORT || 8090),
  dataDir,
  uploadsDir: path.join(dataDir, 'uploads'),
  mediaDir: path.join(dataDir, 'media'),
  dbFile: path.join(dataDir, 'db', 'webtv.db'),
  ffmpeg: env.FFMPEG_PATH || 'ffmpeg',
  ffprobe: env.FFPROBE_PATH || 'ffprobe',
  ffmpegThreads: Number(env.FFMPEG_THREADS || 0),
  // HLS settings: every rendition of every video uses the same ladder and segment
  // length so the linear channel can stitch segments from different videos.
  segmentSeconds: 4,
  fps: 25,
  renditions: [
    { name: '360p', width: 640, height: 360, vbitrate: 800, maxrate: 900, bandwidth: 1000000, codecs: 'avc1.4d401e,mp4a.40.2' },
    { name: '480p', width: 854, height: 480, vbitrate: 1400, maxrate: 1500, bandwidth: 1700000, codecs: 'avc1.4d401e,mp4a.40.2' },
    { name: '720p', width: 1280, height: 720, vbitrate: 2500, maxrate: 2700, bandwidth: 2900000, codecs: 'avc1.4d401f,mp4a.40.2' },
  ],
  // 60 s window: lets viewers pause briefly and still resume, and gives slow
  // connections room to fall behind without dropping off the playlist.
  liveWindowSegments: 15,
};
