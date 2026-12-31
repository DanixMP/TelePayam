# Deployment Guide

## Standard Deployment (4+ cores, 4+ GB RAM)

Full feature set with on-server transcoding:

```bash
# .env
TV_SAMPLE=1
TV_WORKER_ENABLED=1          # Enable background transcoding worker
TV_MAX_UPLOAD_BYTES=536870912  # 512MB (default)
FFMPEG_THREADS=0             # 0 = auto (all cores)
```

Admin uploads raw video → background worker transcodes → HLS ready for streaming.

---

## MVP Deployment (1 vCPU, 1 GB RAM + xray)

**Constrained VPS: No on-server transcoding.** Use pre-built HLS bundles.

### 1. VPS Environment

```bash
# .env on VPS
TV_SAMPLE=1
TV_WORKER_ENABLED=0          # Disable transcoding worker (saves ~100% CPU, 400-800MB RAM)
TV_MAX_UPLOAD_BYTES=52428800 # 50MB max (for .tar.gz bundles only)
```

### 2. Build HLS Offline (on your machine / CI)

```bash
# One-time setup
cd tv-engine
./prepare_offline.sh video.mp4 "Lecture Title" "CS101" "Week 1 introduction"

# Output:
# tv-output/{uuid}/           # Directory with HLS files
# tv-output/{uuid}.tar.gz     # Archive for /import-hls endpoint
```

### 3. Deploy to VPS (Option A: rsync + DB script)

```bash
# Sync media files
rsync -avz tv-output/{uuid}/ root@vps:/opt/telepayam/backend/var/tv-engine/media/

# On VPS - import to database
python3 << 'PYEOF'
import asyncio, json, sys
sys.path.insert(0, '/opt/telepayam/backend')
from app.db.session import SessionLocal
from app.db.models import TvVideo, TvChannel, TvChannelItem
from sqlalchemy import select, func
from uuid import UUID
from pathlib import Path

async def main():
    async with SessionLocal() as db:
        # Ensure channel exists
        if not await db.get(TvChannel, "main"):
            db.add(TvChannel(slug="main", title="TelePayam TV", description="شبکهٔ دانشگاه", epoch_ms=int(__import__('time').time()*1000)))
        
        for meta_file in Path("/opt/telepayam/backend/var/tv-engine/media").glob("*/meta.json"):
            meta = json.loads(meta_file.read_text())
            vid = UUID(meta["id"])
            if not await db.get(TvVideo, vid):
                db.add(TvVideo(**meta))
                pos = await db.scalar(select(func.count(TvChannelItem.id)).where(TvChannelItem.channel_slug=="main"))
                db.add(TvChannelItem(channel_slug="main", position=pos or 0, video_id=vid))
        await db.commit()
        print("Imported videos")

asyncio.run(main())
PYEOF
```

### 4. Deploy to VPS (Option B: Admin UI → Import HLS)

1. Open Admin Panel → Television
2. Click "Import HLS Bundle"
3. Select the `.tar.gz` file from `tv-output/{uuid}.tar.gz`
4. Done — video appears in lineup and library

### 5. Verify

```bash
# Check TV endpoint
curl -H "Authorization: Bearer <token>" https://your-vps/tv/home

# Check HLS playlist
curl https://your-vps/tv/master.m3u8?ticket=<ticket>
```

---

## Environment Variables Reference

| Variable | Default | MVP Value | Description |
|----------|---------|-----------|-------------|
| `TV_SAMPLE` | unset (0) | `1` | Enable TV feature (required) |
| `TV_WORKER_ENABLED` | `1` | `0` | Run background transcoding worker |
| `TV_MAX_UPLOAD_BYTES` | `536870912` (512MB) | `52428800` (50MB) | Max upload size |
| `FFMPEG_THREADS` | `0` (auto) | `1` | FFmpeg thread count (if worker enabled) |
| `TV_PORT` | `8090` | `8090` | tv-engine HTTP port |
| `TV_DATA_DIR` | `backend/var/tv-engine` | same | Data directory for uploads/media |

---

## tv-engine Service (systemd)

```ini
# /etc/systemd/system/telepayam-tv.service
[Unit]
Description=TelePayam TV Engine
After=network.target

[Service]
Type=simple
WorkingDirectory=/opt/telepayam/tv-engine
ExecStart=/usr/bin/node src/server.js
Restart=on-failure
RestartSec=5
Environment=TV_DATA_DIR=/opt/telepayam/backend/var/tv-engine
Environment=TV_PORT=8090
# Environment=FFMPEG_PATH=/usr/bin/ffmpeg
# Environment=FFPROBE_PATH=/usr/bin/ffprobe

[Install]
WantedBy=multi-user.target
```

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now telepayam-tv
```

---

## Nginx Config (Static Media Serving)

```nginx
# In your nginx.conf server block
location /tv/media/ {
    alias /opt/telepayam/backend/var/tv-engine/media/;
    expires 1y;
    add_header Cache-Control "public, immutable";
    add_header Access-Control-Allow-Origin *;
}

location /tv/ {
    proxy_pass http://127.0.0.1:8090/;
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
}
```

---

## Quick Toggle: Disable TV Completely

If TV causes any issues on VPS:

```bash
# .env
TV_SAMPLE=0  # All /tv/* routes return 404, zero overhead
```

No code changes needed — feature flag disables everything instantly.

---

## Scaling Up Later

When you upgrade VPS (e.g., 4 cores / 8 GB):

1. Change `TV_WORKER_ENABLED=1`
2. Increase `TV_MAX_UPLOAD_BYTES=536870912`
3. Set `FFMPEG_THREADS=2` (reserve 2 cores for messenger)
4. Restart services
5. Admin can now upload raw videos — worker auto-transcodes

**Same codebase, zero migration.**