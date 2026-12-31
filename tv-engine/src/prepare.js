import { randomUUID } from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { config } from './config.js';
import { processVideo, run } from './transcode.js';

const inputs = process.argv.slice(2);
if (inputs[0] === '--upload') {
  const id = inputs[1];
  if (!/^[a-f0-9-]{36}$/.test(id)) throw new Error('Invalid upload ID');
  const duration = await processVideo(
    { id, source_file: id + '.mp4' },
    undefined,
    progress => console.log(JSON.stringify({ progress })),
  );
  console.log(JSON.stringify({ duration }));
} else {
  const samples = inputs.length === 1 && inputs[0] === '--sample';
  if (!inputs.length) throw new Error('Usage: node src/prepare.js --sample | video.mp4 [...]');
  const videos = [];
  if (!samples) await run(config.ffprobe, ['-version']);
  fs.mkdirSync(config.uploadsDir, { recursive: true });

  for (const source of samples ? ['testsrc2', 'smptebars'] : inputs) {
    const id = randomUUID();
    const source_file = id + '.mp4';
    const target = path.join(config.uploadsDir, source_file);
    if (samples) {
      await run(config.ffmpeg, [
        '-nostdin', '-f', 'lavfi', '-i', source + '=size=1280x720:rate=25',
        '-t', '32', '-c:v', 'libx264', '-preset', 'veryfast', '-pix_fmt', 'yuv420p', target,
      ]);
    } else {
      fs.copyFileSync(source, target, fs.constants.COPYFILE_EXCL);
    }
    const video = { id, title: path.basename(source), description: '', category: 'عمومی', source_file };
    const duration = await processVideo(video, samples ? { duration: 32, hasVideo: true, hasAudio: false } : undefined);
    videos.push({ id, title: video.title, description: video.description, category: video.category, duration, created_at: Date.now() });
  }
  console.log(JSON.stringify(videos));
  }
