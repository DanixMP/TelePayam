import { randomUUID } from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { config } from './config.js';
import { Channels, Videos } from './db.js';
import { nextTimelineAnchors } from './channel.js';
import { processVideo, run } from './transcode.js';

const inputs = process.argv.slice(2);
const samples = inputs.length === 1 && inputs[0] === '--sample';
if (!inputs.length) throw new Error('Usage: node src/prepare.js --sample | video.mp4 [...]');
const channel = Channels.bySlug('main');
const lineup = Channels.itemIds(channel.id);
if (samples && lineup.length) throw new Error('The channel already has a lineup.');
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
  Videos.insert(video);
  await processVideo(video, samples ? { duration: 32, hasVideo: true, hasAudio: false } : undefined);
  lineup.push(id);
}
Channels.setItems(channel.id, lineup, nextTimelineAnchors(channel));
