"""Playing time of MP3 and MP4 audio, read from the headers without extra packages."""

from pathlib import Path

_BITRATES_V1 = (0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320)
_BITRATES_V2 = (0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160)
_SAMPLE_RATES = {3: (44100, 48000, 32000), 2: (22050, 24000, 16000), 0: (11025, 12000, 8000)}


def audio_duration(path: Path, mime: str) -> float | None:
    """Seconds, or None when the file cannot be read or understood."""
    try:
        if mime == "audio/mpeg":
            return _mp3(path)
        if mime == "audio/mp4":
            return _mp4(path)
    except (OSError, ValueError, IndexError, ZeroDivisionError):
        return None
    return None


def _mp3(path: Path) -> float | None:
    with path.open("rb") as file:
        head = file.read(10)
        start = 0
        if head[:3] == b"ID3":
            # The tag size is "synchsafe": seven bits per byte.
            start = 10 + sum((byte & 0x7F) << shift for byte, shift in zip(head[6:10], (21, 14, 7, 0)))
        file.seek(start)
        data = file.read(64 * 1024)
    for at in range(len(data) - 4):
        if data[at] != 0xFF or data[at + 1] & 0xE0 != 0xE0:
            continue
        version = (data[at + 1] >> 3) & 3
        layer = (data[at + 1] >> 1) & 3
        bitrate_index = data[at + 2] >> 4
        rate_index = (data[at + 2] >> 2) & 3
        if version == 1 or layer != 1 or bitrate_index in (0, 15) or rate_index == 3:
            continue
        bitrate = (_BITRATES_V1 if version == 3 else _BITRATES_V2)[bitrate_index] * 1000
        sample_rate = _SAMPLE_RATES[version][rate_index]
        mono = data[at + 3] >> 6 == 3
        # Variable bitrate files state their frame count in a Xing/Info header.
        side = (17 if mono else 32) if version == 3 else (9 if mono else 17)
        xing = at + 4 + side
        if data[xing : xing + 4] in (b"Xing", b"Info") and data[xing + 7] & 1:
            frames = int.from_bytes(data[xing + 8 : xing + 12], "big")
            return frames * (1152 if version == 3 else 576) / sample_rate
        return (path.stat().st_size - start - at) * 8 / bitrate
    return None


def _mp4(path: Path) -> float | None:
    end = path.stat().st_size
    with path.open("rb") as file:
        position = 0
        while position + 8 <= end:
            file.seek(position)
            header = file.read(8)
            size, name, skip = int.from_bytes(header[:4], "big"), header[4:], 8
            if size == 1:
                size, skip = int.from_bytes(file.read(8), "big"), 16
            elif size == 0:
                size = end - position
            if size < skip:
                return None
            if name == b"moov":
                # Step inside: the movie header is one of its children.
                end, position = position + size, position + skip
                continue
            if name == b"mvhd":
                body = file.read(32)
                if body[0] == 1:
                    scale, length = body[20:24], body[24:32]
                else:
                    scale, length = body[12:16], body[16:20]
                return int.from_bytes(length, "big") / int.from_bytes(scale, "big")
            position += size
    return None
