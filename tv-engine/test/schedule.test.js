// Scheduled programmes interrupting the rotation (no ffmpeg needed: fake HLS output).
import { test } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

const dataDir = fs.mkdtempSync(path.join(os.tmpdir(), 'webtv-sched-'));
process.env.TV_DATA_DIR = dataDir;

const { config } = await import('../src/config.js');
const { Videos, Channels, Programs } = await import('./fixture.js');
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

const A = 'aaaaaaaaaaaaaaaa'; // 10 s: 4 4 2
const B = 'bbbbbbbbbbbbbbbb'; // 13 s: 4 4 4 1
const P = 'cccccccccccccccc'; // 11 s: 4 4 3 (the programme)
fakeVideo(A, [4, 4, 2]);
fakeVideo(B, [4, 4, 4, 1]);
fakeVideo(P, [4, 4, 3]);

const E = 1_000_000; // epoch
const main = () => Channels.bySlug('main');
const reset = (lineup) => {
  for (const p of Programs.forChannel(main().id)) Programs.remove(p.id);
  Channels.setItems(main().id, lineup, { epoch_ms: E, seq_offset: 0, disc_offset: 0 });
  ch.invalidate();
};

function parse(pl) {
  const lines = pl.split('\n');
  const num = (tag) => Number(lines.find((l) => l.startsWith(tag)).split(':')[1]);
  const segs = [];
  let disc = false;
  let pdt = null;
  let dur = null;
  for (const l of lines) {
    if (l === '#EXT-X-DISCONTINUITY') disc = true;
    else if (l.startsWith('#EXT-X-PROGRAM-DATE-TIME:')) pdt = Date.parse(l.slice(25));
    else if (l.startsWith('#EXTINF:')) dur = parseFloat(l.slice(8));
    else if (l.startsWith('/media/')) { segs.push({ uri: l, disc, pdt, dur }); disc = false; }
  }
  return { seq: num('#EXT-X-MEDIA-SEQUENCE'), discSeq: num('#EXT-X-DISCONTINUITY-SEQUENCE'), segs };
}
const last = (t) => parse(ch.livePlaylist(main(), '720p', t)).segs.at(-1);

test('programme starts at the first segment boundary after its scheduled time', () => {
  reset([A, B]);
  Programs.insert(main().id, P, E + 21_000); // B seg 2 airs 18..22 s
  assert.equal(last(E + 21_500).uri, `/media/${B}/720p/seg_00002.ts`);
  const s = last(E + 22_500);
  assert.equal(s.uri, `/media/${P}/720p/seg_00000.ts`);
  assert.equal(s.pdt, E + 22_000);
  assert.ok(s.disc, 'discontinuity before the programme');
});

test('rotation resumes where it was interrupted after the programme', () => {
  // programme airs 22..33 s; filler continues with B seg 3, then A from the top
  assert.equal(last(E + 33_500).uri, `/media/${B}/720p/seg_00003.ts`);
  assert.equal(last(E + 34_500).uri, `/media/${A}/720p/seg_00000.ts`);
});

test('stream stays continuous and consistent across the programme', () => {
  let prev = null;
  for (let t = 0; t < 120; t += 1.5) {
    const p = parse(ch.livePlaylist(main(), '360p', E + t * 1000));
    // air times tile: each segment starts where the previous one ended
    for (let i = 1; i < p.segs.length; i++) {
      assert.equal(p.segs[i].pdt, p.segs[i - 1].pdt + p.segs[i - 1].dur * 1000, `gap at t=${t}`);
    }
    if (prev) {
      assert.ok(p.seq >= prev.seq && p.discSeq >= prev.discSeq, `went backwards at t=${t}`);
      const shift = p.seq - prev.seq;
      if (shift < prev.segs.length) assert.equal(p.segs[0].uri, prev.segs[shift].uri, `identity changed at t=${t}`);
    }
    prev = p;
  }
});

test('now playing follows the programme and lists it as upcoming beforehand', () => {
  const before = ch.nowPlaying(main(), E + 12_000);
  assert.equal(before.current.id, B);
  assert.equal(before.upcoming[0].id, P);
  assert.equal(before.upcoming[0].scheduled, true);
  assert.equal(before.upcoming[0].startsAt, E + 22_000);
  assert.equal(before.upcoming[1].id, B); // resumes after the programme
  assert.equal(before.upcoming[1].startsAt, E + 33_000);

  const during = ch.nowPlaying(main(), E + 27_000);
  assert.equal(during.current.id, P);
  assert.equal(during.current.scheduled, true);
  assert.ok(Math.abs(during.current.elapsed - 5) < 1e-9);
});

test('programme guide shows filler spans around the programme', () => {
  const g = ch.schedule(main(), E, E + 60_000);
  assert.deepEqual(g.map((x) => [x.type, x.start - E, x.end - E]), [
    ['filler', 0, 22_000], ['program', 22_000, 33_000], ['filler', 33_000, 60_000],
  ]);
});

test('adding a future programme does not change what already aired', () => {
  reset([A, B]);
  const before = ch.livePlaylist(main(), '720p', E + 30_000);
  Programs.insert(main().id, P, E + 90_000);
  ch.invalidate();
  assert.equal(ch.livePlaylist(main(), '720p', E + 30_000), before);
});

test('re-anchoring during a programme keeps it on air and sequences increasing', () => {
  reset([A, B]);
  Programs.insert(main().id, P, E + 21_000);
  const t = E + 27_000;
  const old = parse(ch.livePlaylist(main(), '720p', t));
  Channels.setAnchors(main().id, ch.nextTimelineAnchors(main(), t));
  ch.invalidate();
  const now = parse(ch.livePlaylist(main(), '720p', t));
  assert.ok(now.seq > old.seq + old.segs.length - 1);
  assert.ok(now.discSeq > old.discSeq);
  assert.ok(now.segs.at(-1).uri.startsWith(`/media/${P}/`));
});

test('with an empty lineup the channel is only on air during programmes', () => {
  reset([]);
  Programs.insert(main().id, P, E + 50_000);
  ch.invalidate();
  assert.equal(ch.livePlaylist(main(), '720p', E + 10_000), null);
  const np = ch.nowPlaying(main(), E + 10_000);
  assert.equal(np.live, false);
  assert.equal(np.upcoming[0].id, P);
  assert.equal(last(E + 55_000).uri, `/media/${P}/720p/seg_00001.ts`);
  assert.equal(ch.livePlaylist(main(), '720p', E + 70_000), null);
});
