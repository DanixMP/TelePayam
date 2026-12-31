# TelePayam TV

Node.js 24 renders a single prerecorded channel on loopback port 8090. FastAPI
owns the catalog in TelePayam's database, supplies the channel snapshot to
`POST /render` and checks account eligibility on every playlist and segment.
The engine only reads prepared HLS files. Keep it on loopback.

Use the same absolute `TV_DATA_DIR` and `TV_PORT` in both processes if overriding
the defaults. The default media directory is `backend/var/tv-engine/media`.

From the backend directory, apply migrations and choose one initialization
command for an empty database. Use FFmpeg on PATH or set `FFMPEG_PATH`.

```powershell
python -m alembic upgrade head
python -m tools.tv_catalog --legacy   # existing phase-one catalog
python -m tools.tv_catalog --sample   # new installation with two test videos
```

The legacy import reads `db/webtv.db` under the data directory, preserving the
channel clock and segment offsets. Back up the database and media before import.
To append videos use `python -m tools.tv_catalog --videos path/to/video.mp4`
with FFprobe on PATH or `FFPROBE_PATH` set. Run one import at a time with
the engine running when adding to an existing channel.

From the repository root:

```powershell
node tv-engine/src/server.js
node --test tv-engine/test/*.test.js
```

Set `TV_SAMPLE=1` in FastAPI and build Flutter with `--dart-define=TV_SAMPLE=true`
and the API base URL. Use Uvicorn with `--no-access-log` for local tests because
HLS URLs contain short-lived tickets.

The authenticated API under `/api/v1/tv` exposes `GET /home`, `GET /videos`,
`GET /channels/main/schedule` and `POST /playback`. Admins can replace the
lineup and scheduled programmes using `PUT /channels/main/programming` with
`items` (ordered video UUIDs) and `programs` (objects with `video_id` and UTC
`start_ms` in Unix milliseconds).

## Admin panel

Apply migration `0014` and set `TV_SAMPLE=1` on FastAPI. The API process needs
Node.js, FFmpeg and FFprobe on PATH or the corresponding `FFMPEG_PATH` and
`FFPROBE_PATH` variables. Run the engine as described above, then open
`/admin/#tv` and sign in with an active admin or super admin account.

MP4, MOV, WebM and MKV uploads are limited by `TV_MAX_UPLOAD_BYTES` (512 MiB by default). The
background worker converts queued uploads and publishes successful videos
to the archive. Add them to the rotation or schedule and save the programming
separately. The schedule uses the browser's local time. To delete a video,
remove it from the rotation and all scheduled entries and save first.
