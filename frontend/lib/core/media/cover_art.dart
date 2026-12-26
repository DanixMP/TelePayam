import 'dart:convert';
import 'dart:typed_data';

/// Returns the picture embedded in an MP3 (ID3v2.3/2.4) or M4A file, if any.
Uint8List? extractCoverArt(Uint8List bytes) {
  try {
    return _id3(bytes) ?? _mp4(bytes);
  } catch (_) {
    return null; // Malformed tags only mean there is no cover.
  }
}

int _size(Uint8List b, int at, {int bits = 8}) {
  var value = 0;
  for (var i = at; i < at + 4; i++) {
    value = (value << bits) | b[i];
  }
  return value;
}

Uint8List? _id3(Uint8List b) {
  if (b.length < 10 || String.fromCharCodes(b, 0, 3) != 'ID3') return null;
  final version = b[3];
  if (version != 3 && version != 4) return null;
  final end = 10 + _size(b, 6, bits: 7);
  var at = 10;
  if (b[5] & 0x40 != 0) {
    at += version == 4 ? _size(b, at, bits: 7) : _size(b, at) + 4;
  }
  while (at + 10 <= end && at + 10 <= b.length) {
    final size = _size(b, at + 4, bits: version == 4 ? 7 : 8);
    if (size <= 0) break;
    if (String.fromCharCodes(b, at, at + 4) == 'APIC') {
      var i = at + 10;
      final encoding = b[i++];
      while (b[i++] != 0) {} // MIME type
      i++; // Picture type
      if (encoding == 1 || encoding == 2) {
        while (b[i] != 0 || b[i + 1] != 0) {
          i += 2;
        }
        i += 2;
      } else {
        while (b[i++] != 0) {}
      }
      return b.sublist(i, at + 10 + size);
    }
    at += 10 + size;
  }
  return null;
}

Uint8List? _mp4(Uint8List b) {
  if (b.length < 12 || String.fromCharCodes(b, 4, 8) != 'ftyp') return null;
  for (var i = 4; i + 20 < b.length; i++) {
    if (b[i] == 0x63 && // c
        b[i + 1] == 0x6f && // o
        b[i + 2] == 0x76 && // v
        b[i + 3] == 0x72 && // r
        String.fromCharCodes(b, i + 8, i + 12) == 'data') {
      return b.sublist(i + 20, i + 4 + _size(b, i + 4));
    }
  }
  return null;
}

typedef AudioTags = ({String? title, String? artist});

/// Reads title and performer from ID3v2.3/2.4 or M4A metadata.
AudioTags extractTags(Uint8List b) {
  try {
    if (b.length > 10 && String.fromCharCodes(b, 0, 3) == 'ID3') {
      final bits = b[3] == 4 ? 7 : 8;
      final end = 10 + _size(b, 6, bits: 7);
      String? title, artist;
      for (var at = 10; at + 10 <= end && at + 10 <= b.length;) {
        final size = _size(b, at + 4, bits: bits);
        if (size <= 0) break;
        final name = String.fromCharCodes(b, at, at + 4);
        if (name == 'TIT2') title = _text(b.sublist(at + 10, at + 10 + size));
        if (name == 'TPE1') artist = _text(b.sublist(at + 10, at + 10 + size));
        at += 10 + size;
      }
      return (title: title, artist: artist);
    }
    return (title: _atom(b, 'nam'), artist: _atom(b, 'ART'));
  } catch (_) {
    return (title: null, artist: null);
  }
}

String? _text(Uint8List f) {
  var data = f.sublist(1);
  String value;
  if (f[0] == 1 || f[0] == 2) {
    var little = false;
    if (f[0] == 1) {
      little = data[0] == 0xff;
      data = data.sublist(2);
    }
    value = String.fromCharCodes([
      for (var i = 0; i + 1 < data.length; i += 2)
        little
            ? data[i] | (data[i + 1] << 8)
            : (data[i] << 8) | data[i + 1],
    ]);
  } else {
    value = f[0] == 3 ? utf8.decode(data) : latin1.decode(data);
  }
  value = value.split('\u0000').first.trim();
  return value.isEmpty ? null : value;
}

String? _atom(Uint8List b, String name) {
  final key = [0xa9, ...name.codeUnits];
  for (var i = 4; i + 20 < b.length; i++) {
    if (b[i] == key[0] &&
        b[i + 1] == key[1] &&
        b[i + 2] == key[2] &&
        b[i + 3] == key[3] &&
        String.fromCharCodes(b, i + 8, i + 12) == 'data') {
      return utf8.decode(b.sublist(i + 20, i + 4 + _size(b, i + 4)));
    }
  }
  return null;
}
