import fs from 'node:fs';
import path from 'node:path';
import { spawn } from 'node:child_process';
import { config } from './config.js';
import { Videos } from './db.js';

export function run(cmd, args, onStdout) {
  return new Promise((resolve, reject) => {
    const child = spawn(cmd, args, { stdio: ['ignore', 'pipe', 'pipe'] });
    let stdout = '';
    let stderr = '';
    child.stdout.on('data', (d) => {
      const s = d.toString();
      if (onStdout) onStdout(s);
      else stdout += s;
    });
    child.stderr.on('data', (d) => {
      stderr = (stderr + d.toString()).slice(-4000);
    });
    child.on('error', reject);
    child.on('close', (code) => {
      if (code === 0) resolve(stdout);
      else reject(new Error(`${path.basename(cmd)} exited with ${code}: ${stderr.trim().split('\n').slice(-3).join(' | ')}`));
    });
  });
}

export async function probe(file) {
  const out = await run(config.ffprobe, [
    '-v', 'error', '-print_format', 'json', '-show_format', '-show_streams', file,
  ]);
  const info = JSON.parse(out);
  const streams = info.streams || [];
  return {
    duration: Number(info.format?.duration || 0),
    hasVideo: streams.some((s) => s.codec_type === 'video'),
    hasAudio: streams.some((s) => s.codec_type === 'audio'),
  };
}

export function hlsArgs(inputArgs, outDir, hasAudio) {
  const { renditions, fps, segmentSeconds } = config;
  const n = renditions.length;
  const args = ['-hide_banner', '-y', '-nostdin', ...inputArgs];
  if (!hasAudio) args.push('-f', 'lavfi', '-i', 'anullsrc=r=48000:cl=stereo');

  // Normalise every source to the same frame rate, resolution and aspect (letterboxed 16:9).
  const splits = renditions.map((_, i) => `[s${i}]`).join('');
  const scales = renditions.map((r, i) =>
    `[s${i}]scale=${r.width}:${r.height}:force_original_aspect_ratio=decrease,` +
    `pad=${r.width}:${r.height}:(ow-iw)/2:(oh-ih)/2:color=black,setsar=1,format=yuv420p[v${i}]`,
  ).join(';');
  args.push('-filter_complex', `[0:v:0]fps=${fps},split=${n}${splits};${scales}`);

  const audioInput = hasAudio ? '0:a:0' : '1:a:0';
  renditions.forEach((_, i) => args.push('-map', `[v${i}]`, '-map', audioInput));
  if (!hasAudio) args.push('-shortest');

  const gop = fps * segmentSeconds;
  args.push(
    '-c:v', 'libx264', '-preset', 'veryfast', '-profile:v', 'main',
    '-g', String(gop), '-keyint_min', String(gop), '-sc_threshold', '0',
    '-force_key_frames', `expr:gte(t,n_forced*${segmentSeconds})`,
  );
  renditions.forEach((r, i) => args.push(
    `-b:v:${i}`, `${r.vbitrate}k`, `-maxrate:v:${i}`, `${r.maxrate}k`, `-bufsize:v:${i}`, `${r.maxrate * 2}k`,
  ));
  args.push('-c:a', 'aac', '-b:a', '128k', '-ar', '48000', '-ac', '2');
  if (config.ffmpegThreads) args.push('-threads', String(config.ffmpegThreads));
  args.push(
    '-f', 'hls',
    '-hls_time', String(segmentSeconds),
    '-hls_playlist_type', 'vod',
    '-hls_flags', 'independent_segments',
    '-hls_segment_type', 'mpegts',
    '-hls_segment_filename', path.join(outDir, '%v', 'seg_%05d.ts'),
    '-master_pl_name', 'master.m3u8',
    '-var_stream_map', renditions.map((r, i) => `v:${i},a:${i},name:${r.name}`).join(' '),
    '-progress', 'pipe:1', '-nostats',
    path.join(outDir, '%v', 'index.m3u8'),
  );
  return args;
}

export async function processVideo(video, knownInfo) {
  const input = path.join(config.uploadsDir, video.source_file);
  const outDir = path.join(config.mediaDir, video.id);
  const tmpDir = `${outDir}.tmp`;
  Videos.update(video.id, { status: 'processing', progress: 0, error: null });
  console.log(`[transcode] start ${video.id} "${video.title}"`);
  const started = Date.now();

  try {
    const info = knownInfo ?? await probe(input);
    if (!info.hasVideo) throw new Error('فایل ویدیویی معتبر نیست (جریان تصویر ندارد).');
    if (!info.duration) throw new Error('مدت ویدیو قابل تشخیص نیست.');

    fs.rmSync(tmpDir, { recursive: true, force: true });
    for (const r of config.renditions) fs.mkdirSync(path.join(tmpDir, r.name), { recursive: true });

    let lastWrite = 0;
    await run(config.ffmpeg, hlsArgs(['-i', input], tmpDir, info.hasAudio), (chunk) => {
      const m = chunk.match(/out_time_us=(\d+)/g);
      if (!m) return;
      const us = Number(m[m.length - 1].split('=')[1]);
      const progress = Math.min(0.99, us / 1e6 / info.duration);
      if (Date.now() - lastWrite > 1000) {
        lastWrite = Date.now();
        Videos.update(video.id, { progress });
      }
    });

    await run(config.ffmpeg, [
      '-hide_banner', '-y', '-nostdin', '-ss', String(Math.min(info.duration * 0.2, 30)), '-i', input,
      '-frames:v', '1', '-vf', 'scale=640:360:force_original_aspect_ratio=decrease,pad=640:360:(ow-iw)/2:(oh-ih)/2',
      '-q:v', '3', path.join(tmpDir, 'thumb.jpg'),
    ]);

    fs.rmSync(outDir, { recursive: true, force: true });
    fs.renameSync(tmpDir, outDir);
    Videos.update(video.id, { status: 'ready', progress: 1, duration: info.duration });
    console.log(`[transcode] done ${video.id} in ${((Date.now() - started) / 1000).toFixed(1)}s`);
  } catch (err) {
    fs.rmSync(tmpDir, { recursive: true, force: true });
    console.error(`[transcode] failed ${video.id}:`, err.message);
    Videos.update(video.id, { status: 'failed', error: String(err.message).slice(0, 500) });
    throw err;
  }
}
