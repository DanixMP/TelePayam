"""Generate the local TV sample with FFmpeg. Run from backend/."""

import subprocess
import sys
from pathlib import Path

output = Path(__file__).resolve().parents[1] / "var" / "tv-sample"
output.mkdir(parents=True, exist_ok=True)
subprocess.run(
    [
        sys.argv[1] if len(sys.argv) > 1 else "ffmpeg",
        "-y",
        "-loglevel",
        "error",
        "-f",
        "lavfi",
        "-i",
        "testsrc2=size=640x360:rate=25",
        "-f",
        "lavfi",
        "-i",
        "sine=frequency=440:sample_rate=48000",
        "-t",
        "60",
        "-c:v",
        "libx264",
        "-preset",
        "veryfast",
        "-g",
        "100",
        "-sc_threshold",
        "0",
        "-pix_fmt",
        "yuv420p",
        "-c:a",
        "aac",
        "-af",
        "volume=0.05",
        "-hls_time",
        "4",
        "-hls_playlist_type",
        "vod",
        "-hls_flags",
        "independent_segments",
        "-hls_segment_filename",
        "%d.ts",
        "sample.m3u8",
    ],
    cwd=output,
    check=True,
)
