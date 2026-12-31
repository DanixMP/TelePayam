// Virtual linear channel: stitches the VOD HLS segments of the channel's videos into
// an endless, wall-clock-driven live playlist. No re-encoding happens at playback time.
//
// The stream is a sequence of blocks starting at the channel's epoch:
//
//   [filler: rotation of the lineup] [programme at its scheduled time] [filler resumes] ...
//
// Filler plays the lineup in a loop and only advances while it is on air, so after a
// programme it resumes where it was interrupted. A programme starts at the first
// segment boundary at or after its scheduled time (a few seconds late at most), which
// keeps the stream continuous. Segment numbers and discontinuity counts are computed
// analytically per block, so nothing walks the stream's history segment by segment.
//
import fs from 'node:fs';
import path from 'node:path';
import { config } from './config.js';

const EPS = 1e-6;
const REF = config.renditions[config.renditions.length - 1].name; // timing reference

/** Parse a VOD media playlist into [{ dur, uri }]. */
export function parseMediaPlaylist(text) {
  const segs = [];
  let dur = null;
  for (const raw of text.split(/\r?\n/)) {
    const line = raw.trim();
    if (line.startsWith('#EXTINF:')) dur = parseFloat(line.slice(8));
    else if (line && !line.startsWith('#') && dur !== null) {
      segs.push({ dur, uri: line });
      dur = null;
    }
  }
  return segs;
}

const segmentCache = new Map(); // videoId -> { [rendition]: segs[] } | null

function videoSegments(videoId) {
  if (segmentCache.has(videoId)) return segmentCache.get(videoId);
  let result = null;
  try {
    result = {};
    for (const r of config.renditions) {
      const file = path.join(config.mediaDir, videoId, r.name, 'index.m3u8');
      result[r.name] = parseMediaPlaylist(fs.readFileSync(file, 'utf8'));
      if (!result[r.name].length) throw new Error('empty playlist');
    }
  } catch {
    result = null;
  }
  if (result) segmentCache.set(videoId, result);
  return result;
}

/** A playable video: its segments plus prefix start times (seconds) on the reference rendition. */
function track(channel, videoId) {
  const v = channel.videos[videoId];
  if (!v || v.id !== videoId) return null;
  const segs = videoSegments(videoId);
  if (!segs) return null;
  const count = Math.min(...config.renditions.map((r) => segs[r.name].length));
  const starts = [0];
  for (let s = 0; s < count; s++) starts.push(starts[s] + segs[REF][s].dur);
  return { video: v, segs, count, starts, total: starts[count] };
}

const fillerCache = new Map(); // slug -> filler

export function invalidate(videoId) {
  if (videoId) { segmentCache.delete(videoId); }
  fillerCache.clear();
}

/** The rotation: every segment of every ready lineup video, flattened, with prefix sums. */
function filler(channel) {
  const rev = channelRev(channel);
  const cached = fillerCache.get(channel.slug);
  if (cached && cached.rev === rev) return cached;

  const items = channel.items.map(id => track(channel, id)).filter(Boolean);
  const flat = []; // { itemIdx, seg, start, dur }
  const startsPrefix = [0]; // number of video starts in flat[0..i)
  let t = 0;
  items.forEach((it, itemIdx) => {
    for (let s = 0; s < it.count; s++) {
      const dur = it.segs[REF][s].dur;
      flat.push({ itemIdx, seg: s, start: t, dur });
      startsPrefix.push(startsPrefix[startsPrefix.length - 1] + (s === 0 ? 1 : 0));
      t += dur;
    }
  });
  const f = { rev, items, flat, startsPrefix, N: flat.length, V: items.length, T: t };
  fillerCache.set(channel.slug, f);
  return f;
}

function channelRev(c) {
  // Cached tracks also hold the displayed title, description and category.
  return JSON.stringify([c.epoch_ms, c.seq_offset, c.disc_offset, c.items, c.videos]);
}

/** Last index i with arr[i] <= x (arr ascending). */
function floorIndex(arr, x, getter = (v) => v) {
  let lo = 0;
  let hi = arr.length - 1;
  while (lo < hi) {
    const mid = (lo + hi + 1) >> 1;
    if (getter(arr[mid]) <= x + EPS) lo = mid;
    else hi = mid - 1;
  }
  return lo;
}

// Filler cursor arithmetic: cursor c is a global (ever-increasing) filler segment index.
const cum = (F, c) => Math.floor(c / F.N) * F.T + F.flat[c % F.N].start; // seconds of filler before c
const fsc = (F, c) => Math.floor(c / F.N) * F.V + F.startsPrefix[c % F.N]; // video starts before c

/** Smallest cursor c with cum(c) >= target seconds. */
function cursorAtOrAfter(F, target) {
  let loop = Math.floor(target / F.T);
  const rem = target - loop * F.T;
  let i = F.flat.findIndex((x) => x.start >= rem - EPS);
  if (i < 0) { loop += 1; i = 0; }
  return loop * F.N + i;
}

/** Cursor of the segment on air when filler has played `target` seconds. */
function cursorAt(F, target) {
  const loop = Math.floor(target / F.T + EPS);
  const rem = Math.max(0, target - loop * F.T);
  return loop * F.N + floorIndex(F.flat, rem, (x) => x.start);
}

/** Programmes in start order. */
function events(channel) {
  const list = channel.programs
    .map((p) => ({ kind: 'program', start: p.start_ms, program: p, track: track(channel, p.video_id) }));
  return list.filter((e) => e.track).sort((a, b) => a.start - b.start);
}

/**
 * Lay out the channel's blocks from its epoch up to `until` (ms). The last block is an
 * endless filler (or nothing, if the lineup is empty and only programmes exist).
 */
function blocks(channel, until) {
  const F = filler(channel);
  const out = [];
  let t = channel.epoch_ms;
  let c = 0;
  let abs = 0;
  let disc = -1; // discontinuity count of the previous segment

  const pushFiller = (tEnd) => {
    if (tEnd <= t + EPS) return;
    if (!F.N) {
      if (Number.isFinite(tEnd)) out.push({ type: 'gap', t0: t, durMs: tEnd - t, abs0: abs, count: 0 });
      t = tEnd;
      return;
    }
    let count = Infinity;
    let durMs = Infinity;
    if (Number.isFinite(tEnd)) {
      const c1 = cursorAtOrAfter(F, cum(F, c) + (tEnd - t) / 1000);
      count = c1 - c;
      durMs = (cum(F, c1) - cum(F, c)) * 1000;
    }
    const discFirst = disc + 1;
    out.push({ type: 'filler', t0: t, durMs, abs0: abs, count, c0: c, discFirst });
    if (!Number.isFinite(count)) return;
    disc = discFirst + (fsc(F, c + count) - fsc(F, c + 1));
    t += durMs;
    abs += count;
    c += count;
  };

  for (const e of events(channel)) {
    if (e.start >= until) break;
    if (e.start + e.track.total * 1000 <= channel.epoch_ms) continue; // ended before epoch
    if (e.start > t) pushFiller(e.start);
    // An event already running at the epoch joins in progress; one delayed by the
    // previous block starts from its beginning.
    let k0 = 0;
    if (e.start < channel.epoch_ms) k0 = floorIndex(e.track.starts.slice(0, -1), (t - e.start) / 1000);
    const count = e.track.count - k0;
    if (count <= 0) continue;
    const durMs = (e.track.total - e.track.starts[k0]) * 1000;
    const discFirst = disc + 1;
    out.push({
      type: e.kind, t0: t, durMs, abs0: abs, count, k0, track: e.track, discFirst,
      program: e.program,
    });
    disc = discFirst;
    t += durMs;
    abs += count;
  }
  pushFiller(Infinity);
  return { F, list: out };
}

/** Describe segment `abs` (stream index) within block b. */
function segmentIn(F, b, abs) {
  const i = abs - b.abs0;
  if (b.type !== 'filler') { // programme
    const k = b.k0 + i;
    return {
      abs, block: b, track: b.track, seg: k,
      air: b.t0 + (b.track.starts[k] - b.track.starts[b.k0]) * 1000,
      dur: b.track.segs[REF][k].dur,
      disc: b.discFirst, boundary: i === 0,
    };
  }
  const c = b.c0 + i;
  const f = F.flat[c % F.N];
  return {
    abs, block: b, track: F.items[f.itemIdx], seg: f.seg,
    air: b.t0 + (cum(F, c) - cum(F, b.c0)) * 1000,
    dur: f.dur,
    disc: b.discFirst + (fsc(F, c + 1) - fsc(F, b.c0 + 1)),
    boundary: i === 0 || f.seg === 0,
  };
}

/** The segment on air at time `t`, or null if nothing is on air. */
function locate(channel, t) {
  if (t < channel.epoch_ms) t = channel.epoch_ms;
  const { F, list } = blocks(channel, t + 1);
  if (!list.length) return null;
  const bi = floorIndex(list, t, (b) => b.t0);
  const b = list[bi];
  if (b.t0 > t + EPS || t >= b.t0 + b.durMs - EPS) return null; // before first block / after the last
  if (b.type === 'gap') return null;
  let i;
  if (b.type !== 'filler') {
    const off = b.track.starts[b.k0] + (t - b.t0) / 1000;
    i = floorIndex(b.track.starts.slice(0, -1), off) - b.k0;
  } else {
    i = cursorAt(F, cum(F, b.c0) + (t - b.t0) / 1000) - b.c0;
  }
  return { F, list, seg: segmentIn(F, b, b.abs0 + i) };
}

/** Segment by stream index, given the block list. */
function segmentAt(F, list, abs) {
  // Empty gap blocks share abs0 with the next block; rank them just before it.
  const bi = floorIndex(list, abs, (b) => (b.count === 0 ? b.abs0 - 0.5 : b.abs0));
  return segmentIn(F, list[bi], abs);
}

export function livePlaylist(channel, renditionName, now = Date.now()) {
  const loc = locate(channel, now);
  if (!loc) return null;
  const { F, list } = loc;
  const first = Math.max(0, loc.seg.abs - config.liveWindowSegments + 1);

  const out = [];
  let firstDisc = null;
  let target = config.segmentSeconds;
  for (let abs = first; abs <= loc.seg.abs; abs++) {
    const s = segmentAt(F, list, abs);
    if (firstDisc === null) firstDisc = s.disc;
    else if (s.boundary) out.push('#EXT-X-DISCONTINUITY');
    const seg = s.track.segs[renditionName][s.seg];
    target = Math.max(target, Math.ceil(seg.dur - EPS));
    // Wall-clock air time of this segment, so the player can tell the UI exactly which
    // moment of the schedule it is showing, regardless of each viewer's latency.
    out.push(`#EXT-X-PROGRAM-DATE-TIME:${new Date(Math.round(s.air)).toISOString()}`);
    out.push(`#EXTINF:${seg.dur.toFixed(3)},`);
    out.push(`/media/${s.track.video.id}/${renditionName}/${seg.uri}`);
  }

  return [
    '#EXTM3U',
    '#EXT-X-VERSION:3',
    `#EXT-X-TARGETDURATION:${target}`,
    `#EXT-X-MEDIA-SEQUENCE:${channel.seq_offset + first}`,
    `#EXT-X-DISCONTINUITY-SEQUENCE:${channel.disc_offset + firstDisc}`,
    ...out,
    '',
  ].join('\n');
}

export function liveMaster(channel) {
  const lines = ['#EXTM3U', '#EXT-X-VERSION:3', '#EXT-X-INDEPENDENT-SEGMENTS'];
  for (const r of config.renditions) {
    lines.push(
      `#EXT-X-STREAM-INF:BANDWIDTH=${r.bandwidth},RESOLUTION=${r.width}x${r.height},CODECS="${r.codecs}"`,
      `${r.name}.m3u8`,
    );
  }
  return `${lines.join('\n')}\n`;
}

/**
 * Walk forward from time `from` and yield { track, start, program } each time a new
 * video goes on air (the video on air at `from` is not included).
 */
function* upcomingFrom(channel, from, horizonMs) {
  const { F, list } = blocks(channel, from + horizonMs);
  for (const b of list) {
    const bEnd = b.t0 + b.durMs;
    if (bEnd <= from + EPS || b.type === 'gap') continue;
    if (b.t0 > from + EPS) {
      const first = segmentIn(F, b, b.abs0);
      yield { track: first.track, start: b.t0, program: b.type === 'program' ? b.program : null };
    }
    if (b.type !== 'filler') continue;
    // Next video starts inside this filler block.
    let c = b.t0 > from ? b.c0 : cursorAt(F, cum(F, b.c0) + (from - b.t0) / 1000);
    for (;;) {
      c += F.items[F.flat[c % F.N].itemIdx].count - F.flat[c % F.N].seg; // start of next video
      if (c >= b.c0 + b.count) break;
      const start = b.t0 + (cum(F, c) - cum(F, b.c0)) * 1000;
      if (start > from + horizonMs) return;
      yield { track: F.items[F.flat[c % F.N].itemIdx], start, program: null };
    }
  }
}

/** Now-playing info plus the upcoming lineup, as seen at time `now`. */
export function nowPlaying(channel, now = Date.now(), upcomingCount = 5) {
  const upcoming = [];
  for (const u of upcomingFrom(channel, now, 48 * 3600 * 1000)) {
    upcoming.push({ ...publicVideo(u.track.video), startsAt: u.start, scheduled: Boolean(u.program) });
    if (upcoming.length >= upcomingCount) break;
  }
  const loc = locate(channel, now);
  if (!loc) return { channel: publicChannel(channel), live: false, current: null, upcoming };
  const s = loc.seg;
  const elapsed = s.track.starts[s.seg] + (now - s.air) / 1000;
  return {
    channel: publicChannel(channel),
    live: true,
    current: {
      ...publicVideo(s.track.video), elapsed,
      duration: s.track.total,
      startedAt: now - elapsed * 1000, scheduled: s.block.type === 'program',
    },
    upcoming,
  };
}

/**
 * Programme guide between `from` and `to`: scheduled programmes as their own entries,
 * the rotation in between collapsed into "filler" spans.
 */
export function schedule(channel, from, to) {
  const { list } = blocks(channel, to);
  const out = [];
  for (const b of list) {
    const start = b.t0;
    const end = b.t0 + b.durMs;
    if (end <= from || start >= to) continue;
    if (b.type === 'program') {
      out.push({
        type: 'program', programId: b.program.id, start, end,
        scheduledAt: b.program.start_ms, video: publicVideo(b.track.video),
      });
    } else {
      out.push({ type: b.type, start, end: Math.min(end, to) });
    }
  }
  // Gaps before the epoch's first programme etc. are covered by the blocks themselves.
  return out;
}

/**
 * Compute new timeline anchors when the stream's past changes (lineup edit, a running
 * or past programme removed), so MEDIA-SEQUENCE and DISCONTINUITY-SEQUENCE keep
 * increasing and connected players don't break.
 */
export function nextTimelineAnchors(channel, now = Date.now()) {
  const loc = locate(channel, now);
  if (!loc) return { epoch_ms: now, seq_offset: channel.seq_offset + config.liveWindowSegments + 1, disc_offset: channel.disc_offset + 1 };
  return {
    epoch_ms: now,
    seq_offset: channel.seq_offset + loc.seg.abs + config.liveWindowSegments + 1,
    disc_offset: channel.disc_offset + loc.seg.disc + 1,
  };
}

/** Nominal length (seconds) of a ready video, for scheduling checks. */
export function videoLength(channel, videoId) {
  return track(channel, videoId)?.total ?? null;
}

export function publicVideo(v) {
  return {
    id: v.id,
    title: v.title,
    description: v.description,
    category: v.category,
    duration: v.duration,
    createdAt: v.created_at,
  };
}

export function publicChannel(c) {
  return { slug: c.slug, title: c.title, description: c.description };
}
