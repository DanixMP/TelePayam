#!/usr/bin/env bash
# Offline HLS transcoder for TelePayam TV MVP
# Usage: ./prepare_offline.sh input.mp4 "Title" "Category" "Description"
# Output: ./tv-output/{video_id}/ (ready to rsync to VPS)

set -euo pipefail

if [[ $# -lt 4 ]]; then
    echo "Usage: $0 <input_video> <title> <category> <description>"
    echo "Example: $0 lecture.mp4 \"Week 1: Intro\" \"CS101\" \"First lecture\""
    exit 1
fi

VIDEO="$1"
TITLE="$2"
CATEGORY="$3"
DESC="$4"

if [[ ! -f "$VIDEO" ]]; then
    echo "Error: Input file not found: $VIDEO"
    exit 1
fi

# Check dependencies
for cmd in ffmpeg ffprobe uuidgen; do
    if ! command -v "$cmd" &> /dev/null; then
        echo "Error: Required command not found: $cmd"
        exit 1
    fi
done

ID=$(uuidgen | tr '[:upper:]' '[:lower:]')
OUTDIR="./tv-output/$ID"
mkdir -p "$OUTDIR"/{360p,480p,720p}

echo "Building HLS for video ID: $ID"
echo "Title: $TITLE"
echo "Category: $CATEGORY"

# Transcode to 3 renditions (360p, 480p, 720p) with aligned keyframes
# Uses same ladder as tv-engine/src/config.js
ffmpeg -hide_banner -y -i "$VIDEO" \
  -filter_complex "[0:v]fps=25,split=3[s0][s1][s2]; \
    [s0]scale=640:360:force_original_aspect_ratio=decrease,pad=640:360:(ow-iw)/2:(oh-ih)/2,setsar=1,format=yuv420p[v0]; \
    [s1]scale=854:480:force_original_aspect_ratio=decrease,pad=854:480:(ow-iw)/2:(oh-ih)/2,setsar=1,format=yuv420p[v1]; \
    [s2]scale=1280:720:force_original_aspect_ratio=decrease,pad=1280:720:(ow-iw)/2:(oh-ih)/2,setsar=1,format=yuv420p[v2]" \
  -map "[v0]" -map "[v1]" -map "[v2]" -map 0:a? \
  -c:v libx264 -preset veryfast -profile:v main \
  -g 100 -keyint_min 100 -sc_threshold 0 -force_key_frames "expr:gte(t,n_forced*4)" \
  -b:v:0 800k -maxrate:v:0 900k -bufsize:v:0 1800k \
  -b:v:1 1400k -maxrate:v:1 1500k -bufsize:v:1 3000k \
  -b:v:2 2500k -maxrate:v:2 2700k -bufsize:v:2 5400k \
  -c:a aac -b:a 128k -ar 48000 -ac 2 \
  -f hls -hls_time 4 -hls_playlist_type vod -hls_flags independent_segments \
  -hls_segment_filename "$OUTDIR/%v/seg_%05d.ts" \
  -master_pl_name master.m3u8 \
  -var_stream_map "v:0,a:0,name:360p v:1,a:1,name:480p v:2,a:2,name:720p" \
  "$OUTDIR/%v/index.m3u8"

# Generate thumbnail (at 20% or 30s, whichever is earlier)
DUR_SEC=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$VIDEO" | awk '{print $1}')
THUMB_TIME=$(awk -v d="$DUR_SEC" 'BEGIN { t = d * 0.2; if (t > 30) t = 30; print t }')
ffmpeg -hide_banner -y -ss "$THUMB_TIME" -i "$VIDEO" -frames:v 1 \
  -vf "scale=640:360:force_original_aspect_ratio=decrease,pad=640:360:(ow-iw)/2:(oh-ih)/2" \
  -q:v 3 "$OUTDIR/thumb.jpg"

# Get duration in milliseconds
DUR_MS=$(awk -v d="$DUR_SEC" 'BEGIN { print int(d * 1000) }')
CREATED_AT=$(date +%s)000

# Write meta.json
cat > "$OUTDIR/meta.json" <<EOF
{
  "id": "$ID",
  "title": "$TITLE",
  "description": "$DESC",
  "category": "$CATEGORY",
  "duration": $DUR_MS,
  "created_at": $CREATED_AT
}
EOF

# Create tar.gz for easy upload via /import-hls
tar -czf "$OUTDIR.tar.gz" -C "$(dirname "$OUTDIR")" "$(basename "$OUTDIR")"

echo ""
echo "✅ Done! Output:"
echo "   Directory: $OUTDIR/"
echo "   Archive:   $OUTDIR.tar.gz (upload via POST /admin/tv/import-hls)"
echo ""
echo "To deploy to VPS:"
echo "   rsync -avz $OUTDIR/ user@vps:/opt/app/backend/var/tv-engine/media/"
echo "   # Then run the DB import script (see DEPLOY.md)"