# TelePayam TV

The local engine uses Node.js 24 and SQLite. It serves one prerecorded channel on
`127.0.0.1:8090`. FastAPI checks the account and playback ticket for every playlist
and segment. Keep the engine private. Its SQLite catalog and generated media live
in `backend/var/tv-engine`. To override the directory, use the same absolute
`TV_DATA_DIR` in both processes. Both also accept `TV_PORT`.

From the repository root, with FFmpeg on PATH or `FFMPEG_PATH` set, run on an empty
channel once:

```powershell
node tv-engine/src/prepare.js --sample
node tv-engine/src/server.js
```

For local video files, install FFprobe or set `FFPROBE_PATH`. The import command
appends converted files to the rotation. Run one import at a time. The engine
reloads the lineup when the database changes.

```powershell
node tv-engine/src/prepare.js path/to/video.mp4
node --test tv-engine/test/*.test.js
```

Enable `TV_SAMPLE=1` in the FastAPI environment and build Flutter with
`--dart-define=TV_SAMPLE=true` and the existing API base URL. For local testing,
use Uvicorn with `--no-access-log` because HLS URLs contain short-lived tickets.
The internal endpoints `/now`, `/schedule` and `/master.m3u8` expose the channel
timeline and HLS metadata. The player obtains its URLs through `/api/v1/tv/playback`.
