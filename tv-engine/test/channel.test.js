// Tests the virtual linear channel against fake HLS output (no ffmpeg needed).
import { test } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

const dataDir = fs.mkdtempSync(path.join(os.tmpdir(), 'webtv-test-'));
process.env.TV_DATA_DIR = dataDir;

const { config } = await import('../src/config.js');
const { Videos, Channels } = await import('./fixture.js');
const ch = await import('../src/channel.js');

function fakeVideo(id, segDurs) {
  for (const r of config.renditions) {
    const dir = path.join(config.mediaDir, id, r.name);
    fs.mkdirSync(dir, { recursive: true });
    const body = ['#EXTM3U', '#EXT-X-PLAYLIST-TYPE:VOD', '#EXT-X-TARGETDURATION:4'];
    segDurs.forEach((d, i) => body.push(`#EXTINF:${d},`, `seg_${String(i).padStart(5, '0')}.ts`));
    body.push('#EXT-X-ENDLIST');
    fs.writeFileSync(path.join(dir, 'index.m3u8'), body.join('\n'));
  }
  Videos.insert({ id, title: id, description: '', category: 'test', source_file: `${id}.mp4` });
  Videos.update(id, { status: 'ready', duration: segDurs.reduce((a, b) => a + b, 0) });
}

const A = 'aaaaaaaaaaaaaaaa';
const B = 'bbbbbbbbbbbbbbbb';
fakeVideo(A, [4, 4, 2]); // 10s
fakeVideo(B, [4, 4, 4, 1]); // 13s

const main = () => Channels.bySlug('main');
Channels.setItems(main().id, [A, B], { epoch_ms: 1_000_000, seq_offset: 0, disc_offset: 0 });

function parse(pl) {
  const lines = pl.split('\n');
  const num = (tag) => Number(lines.find((l) => l.startsWith(tag)).split(':')[1]);
  return {
    seq: num('#EXT-X-MEDIA-SEQUENCE'),
    disc: num('#EXT-X-DISCONTINUITY-SEQUENCE'),
    uris: lines.filter((l) => l.startsWith('/media/')),
    discCount: lines.filter((l) => l === '#EXT-X-DISCONTINUITY').length,
  };
}

test('playlist at epoch starts with first segment', () => {
  const p = parse(ch.livePlaylist(main(), '720p', 1_000_000));
  assert.equal(p.seq, 0);
  assert.equal(p.disc, 0);
  assert.deepEqual(p.uris, [`/media/${A}/720p/seg_00000.ts`]);
});

test('window crosses video boundary with a discontinuity tag', () => {
  // t=21s -> loop 0, offset 21 -> B seg 2 (starts at 18). abs index = 3 + 2 = 5
  const p = parse(ch.livePlaylist(main(), '360p', 1_000_000 + 21_000));
  assert.equal(p.seq, 0);
  assert.equal(p.uris.length, 6);
  assert.equal(p.uris.at(-1), `/media/${B}/360p/seg_00002.ts`);
  assert.equal(p.discCount, 1);
});

test('each segment carries its wall-clock air time', () => {
  // t=21s -> window ends at B seg 2, which went on air at 18s; loop 2 adds 2 * 23s.
  const pl = ch.livePlaylist(main(), '720p', 1_000_000 + 21_000);
  const pdts = pl.split('\n').filter((l) => l.startsWith('#EXT-X-PROGRAM-DATE-TIME:'));
  assert.equal(pdts.length, 6);
  assert.equal(pdts.at(-1), `#EXT-X-PROGRAM-DATE-TIME:${new Date(1_000_000 + 18_000).toISOString()}`);
  const looped = ch.livePlaylist(main(), '720p', 1_000_000 + 46_000 + 1_000).split('\n');
  assert.ok(looped.includes(`#EXT-X-PROGRAM-DATE-TIME:${new Date(1_000_000 + 46_000).toISOString()}`));
});

test('sequence numbers keep increasing across loops', () => {
  let prev = null;
  for (let t = 0; t < 200; t += 1.5) {
    const p = parse(ch.livePlaylist(main(), '720p', 1_000_000 + t * 1000));
    if (prev) {
      assert.ok(p.seq >= prev.seq, `seq went backwards at t=${t}`);
      assert.ok(p.disc >= prev.disc, `disc went backwards at t=${t}`);
      // A segment present in both playlists must have the same discontinuity number.
      const shift = p.seq - prev.seq;
      if (shift < prev.uris.length) assert.equal(prev.uris[shift], p.uris[0]);
    }
    prev = p;
  }
});

test('lineup change keeps sequences monotonic', () => {
  const now = 1_000_000 + 500_000;
  const before = parse(ch.livePlaylist(main(), '720p', now));
  const anchors = ch.nextTimelineAnchors(main(), now);
  Channels.setItems(main().id, [B], anchors);
  ch.invalidate();
  const after = parse(ch.livePlaylist(main(), '720p', now));
  assert.ok(after.seq > before.seq + before.uris.length - 1);
  assert.ok(after.disc > before.disc + before.discCount);
  assert.deepEqual(after.uris, [`/media/${B}/720p/seg_00000.ts`]);
});

test('now playing reports current and upcoming', () => {
  Channels.setItems(main().id, [A, B], { epoch_ms: 0, seq_offset: 0, disc_offset: 0 });
  ch.invalidate();
  const np = ch.nowPlaying(main(), 12_000); // offset 12 -> B, 2s in
  assert.equal(np.current.id, B);
  assert.ok(Math.abs(np.current.elapsed - 2) < 1e-9);
  assert.equal(np.upcoming[0].id, A);
  assert.equal(np.upcoming[0].startsAt, 12_000 + 11_000);
});
