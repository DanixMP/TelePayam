"""Cover art embedded in MP3 (ID3v2) and M4A files, read without extra packages."""

from pathlib import Path

_MAX_TAG_BYTES = 8 * 1024 * 1024


def audio_cover(path: Path, mime: str) -> tuple[bytes, str] | None:
    """The picture and its MIME type, or None when the file has no usable cover."""
    try:
        if mime == "audio/mpeg":
            picture = _id3(path)
        elif mime == "audio/mp4":
            picture = _mp4(path)
        else:
            return None
    except (OSError, ValueError, IndexError):
        return None
    if not picture:
        return None
    # The type comes from the bytes: what the tag claims is not to be trusted.
    if picture.startswith(b"\xff\xd8\xff"):
        return picture, "image/jpeg"
    if picture.startswith(b"\x89PNG\r\n\x1a\n"):
        return picture, "image/png"
    if picture.startswith(b"RIFF") and picture[8:12] == b"WEBP":
        return picture, "image/webp"
    if picture.startswith((b"GIF87a", b"GIF89a")):
        return picture, "image/gif"
    return None


def _number(data: bytes, bits: int = 8) -> int:
    value = 0
    for byte in data:
        value = (value << bits) | byte
    return value


def _id3(path: Path) -> bytes | None:
    with path.open("rb") as file:
        head = file.read(10)
        if len(head) < 10 or head[:3] != b"ID3" or head[3] not in (2, 3, 4):
            return None
        version, flags = head[3], head[5]
        tag = file.read(min(_number(head[6:10], 7), _MAX_TAG_BYTES))
    # Before 2.4 "unsynchronisation" applies to the whole tag.
    if version < 4 and flags & 0x80:
        tag = tag.replace(b"\xff\x00", b"\xff")
    at = 0
    if version > 2 and flags & 0x40:  # extended header
        at = _number(tag[:4], 7) if version == 4 else _number(tag[:4]) + 4
    id_length, header = (3, 6) if version == 2 else (4, 10)
    found = None
    while at + header <= len(tag) and tag[at]:
        name = tag[at : at + id_length]
        size = _number(tag[at + id_length : at + id_length * 2], 7 if version == 4 else 8)
        frame_flags = tag[at + 9] if version > 2 else 0
        body = tag[at + header : at + header + size]
        at += header + size
        if name not in (b"APIC", b"PIC"):
            continue
        if version == 3 and frame_flags & 0xC0 or version == 4 and frame_flags & 0x0C:
            continue  # compressed or encrypted
        if version == 4:
            if frame_flags & 0x01:  # data length indicator
                body = body[4:]
            if frame_flags & 0x02 or flags & 0x80:
                body = body.replace(b"\xff\x00", b"\xff")
        encoding = body[0]
        if version == 2:
            start = 4  # three letter image format
        else:
            start = body.index(0, 1) + 1  # MIME type
        picture_type = body[start]
        start += 1
        if encoding in (1, 2):  # UTF-16 description ends in an aligned double zero
            while body[start] or body[start + 1]:
                start += 2
            start += 2
        else:
            start = body.index(0, start) + 1
        if picture_type == 3:  # front cover
            return body[start:]
        found = found or body[start:]
    return found


def _mp4(path: Path) -> bytes | None:
    end = path.stat().st_size
    wanted = [b"moov", b"udta", b"meta", b"ilst", b"covr", b"data"]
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
            if name != wanted[0]:
                position += size
                continue
            wanted.pop(0)
            if not wanted:
                length = size - skip - 8  # type and locale come before the picture
                if not 0 < length <= _MAX_TAG_BYTES:
                    return None
                file.seek(position + skip + 8)
                return file.read(length)
            # "meta" has four bytes of version and flags before its children.
            end, position = position + size, position + skip + (4 if name == b"meta" else 0)
    return None
